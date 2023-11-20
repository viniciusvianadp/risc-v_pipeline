entity ex_stage is
    port(
        -- inputs
        id_ex_readData1 : in bit_vector(63 downto 0);
        id_ex_readData2 : in bit_vector(63 downto 0);
        id_ex_instruct_extended : in bit_vector(63 downto 0);
        id_ex_control_ex : in bit_vector(2 downto 0);
        id_ex_aluCtl_inst : in bit_vector(3 downto 0);
        id_ex_PC_out : in bit_vector(63 downto 0);
        ex_mem_registerRd : in bit_vector(4 downto 0);
        ex_mem_regWrite : in bit;
        ex_mem_ula_result : in bit_vector(63 downto 0);
        mem_wb_registerRd : in bit_vector(4 downto 0);
        mem_wb_regWrite : in bit;
        mem_wb_writeData : in bit_vector(63 downto 0);
        rs1 : in bit_vector(4 downto 0);
        rs2 : in bit_vector(4 downto 0);
        -- outputs
        pcBranch : out bit_vector(63 downto 0);
        ula_result : out bit_vector(63 downto 0);
        ula_zero : out bit
    );
end entity;


architecture ex_arc of ex_stage is
    component mux2to1 is
        generic(
            size : natural := 64
        );
        port(
            i0, i1: in bit_vector (size-1 downto 0);
            o : out bit_vector (size-1 downto 0);
            sel : in bit
        );
    end component mux2to1;
    component alu is
        generic (
          size : natural := 64
        );
        port (
          A, B : in  bit_vector(size-1 downto 0); -- inputs
          F    : out bit_vector(size-1 downto 0); -- output
          S    : in  bit_vector(3 downto 0); -- op selection
          Z    : out bit; -- zero flag
          Ov   : out bit; -- overflow flag
          Co   : out bit  -- carry out 
        );
    end component alu;
    component shiftleft1 is
        generic(
          ws: natural := 64); -- word size
        port(
          i: in  bit_vector(ws-1 downto 0); -- input
          o: out bit_vector(ws-1 downto 0)  -- output
        );
    end component shiftleft1;
    component alu_control is
        port(
        aluOp: in bit_vector(1 downto 0);
        aluCtrl: out bit_vector(3 downto 0);
        i_30: in bit;
        func3: in bit_vector(2 downto 0)
        );
       end component alu_control;
    component mux4to1 is
      generic(
        size : natural := 64
      );
      port(
          i0, i1, i2, i3: in bit_vector (size-1 downto 0);
          sel: in bit_vector(1 downto 0);
          o: out bit_vector (size-1 downto 0)
      );
    end component mux4to1;
    component forwarding_unit is
      port(
        ex_mem_registerRd : in bit_vector(4 downto 0);
        ex_mem_regWrite : in bit;
        mem_wb_registerRd : in bit_vector(4 downto 0);
        mem_wb_regWrite : in bit;
        rs1: in bit_vector(4 downto 0);
        rs2: in bit_vector(4 downto 0);
        forwardA: out bit_vector(1 downto 0);
        forwardB: out bit_vector(1 downto 0)
      );
    end component forwarding_unit;

       signal forwarding_aluA, forwarding_aluB : bit_vector(63 downto 0);
       signal forwardA, forwardB : bit_vector(1 downto 0);
       signal aluB : bit_vector(63 downto 0);
       signal aluCtrl : bit_vector(3 downto 0);
       signal shiftleft_result : bit_vector(63 downto 0);

  begin
     
      -------------------------------------------------------------------------
      -- STAGE 3: EXECUTE
      -------------------------------------------------------------------------

      alu_src : mux2to1
        generic map(size => 64)
        port map(
          i0 => id_ex_readData2,
          i1 => id_ex_instruct_extended, 
          o => aluB, 
          sel => id_ex_control_ex(0)
       );

      forwarding: forwarding_unit
        port map(
          ex_mem_registerRd => ex_mem_registerRd,
          ex_mem_regWrite => ex_mem_regWrite,
          mem_wb_registerRd => mem_wb_registerRd,
          mem_wb_regWrite => mem_wb_regWrite,
          rs1 => rs1,
          rs2 => rs2,
          forwardA => forwardA,
          forwardB => forwardB
       );

      aluA_sel : mux4to1
        generic map(
          size => 64
        )
        port map(
          i0 => id_ex_readData1,
          i1 => mem_wb_writeData,
          i2 => ex_mem_ula_result, 
          i3 => (others => '0'),
          sel => forwardA,
          o => forwarding_aluA
       );

      aluB_sel : mux4to1
        generic map(
          size => 64
        )
        port map(
          i0 => aluB,
          i1 => mem_wb_writeData,
          i2 => ex_mem_ula_result, 
          i3 => (others => '0'),
          sel => forwardB,
          o => forwarding_aluB
       );

      ula : alu
        port map(
          A => forwarding_aluA, 
          B => forwarding_aluB, 
          F => ula_result, 
          S => aluCtrl, 
          Z => ula_zero, 
          Ov => open, 
          Co => open
       );

       somador_PCbranch : alu
          port map(
            A => id_ex_PC_out, 
            B => shiftleft_result, 
            F => pcBranch, 
            S => "0010", -- add
            Z => open,
            Ov => open,
            Co => open
         );

        shift_left : shiftleft1
          generic map(ws => 64)
          port map(
            i => id_ex_instruct_extended, 
            o => shiftleft_result
        );

        alucontrol_uc: alu_control
         port map(
          aluOp => id_ex_control_ex(2 downto 1), 
          aluCtrl => aluCtrl, 
          i_30 => id_ex_aluCtl_inst(3), 
          func3 => id_ex_aluCtl_inst(2 downto 0)
          );

end architecture;