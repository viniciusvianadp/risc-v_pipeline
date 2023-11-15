library IEEE;
use IEEE.numeric_bit.all;
use IEEE.math_real.all;

entity processor_df is
  port(
    -- Common
    clock : in bit;
    reset : in bit;
    -- From Control Unit
    branch: in bit;
    memRead: in bit;
    memToReg: in bit;
    aluOp: in bit_vector(1 downto 0);
    memWrite: in bit;
    aluSrc: in bit;
    regWrite: in bit;
    -- To Control Unit
    opcode: out bit_vector(6 downto 0);
    -- IM interface
    imAddr: out bit_vector(63 downto 0);
    imOut:  in bit_vector(31 downto 0);
    -- DM interface
    dmMemRead: out bit;
    dmMemWrite: out bit;
    dmAddr: out bit_vector(63 downto 0);
    dmIn:   out bit_vector(63 downto 0);
    dmOut:  in bit_vector(63 downto 0)
  );
end entity processor_df;

architecture processor_df_arc of processor_df is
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
    component shiftleft1 is
        generic(
          ws: natural := 64); -- word size
        port(
          i: in  bit_vector(ws-1 downto 0); -- input
          o: out bit_vector(ws-1 downto 0)  -- output
        );
    end component shiftleft1;
    component signExtend is
        port(
            i: in  bit_vector(31 downto 0); -- input
            o: out bit_vector(63 downto 0) -- output
        );
    end component signExtend;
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
    component regfile is
        generic(
            reg_n:  natural := 10;
            word_s: natural := 64
        );
        port(
          clock:        in   bit;
          reset:        in   bit;
          regWrite:     in   bit;
          rr1, rr2, wr: in   bit_vector(natural(ceil(log2(real(reg_n))))-1 downto 0);
          d:            in   bit_vector(word_s-1 downto 0);
          q1, q2:       out  bit_vector(word_s-1 downto 0)
        );
    end component regfile;
    component PC is
        generic(
            size : natural := 32
        );
        port (
            r, clk: in bit;
            i : in bit_vector (size-1 downto 0);
            o : out bit_vector (size-1 downto 0)
        );
    end component PC;
    component reg is
      generic(
      size : natural := 64
      );
      port (
          en, r, clk: in bit;
          i : in bit_vector (size-1 downto 0);
          o : out bit_vector (size-1 downto 0)
      );
     end component;
     component alu_control is
      port(
      aluOp: in bit_vector(1 downto 0);
      aluCtrl: out bit_vector(3 downto 0);
      i_30: in bit;
      func3: in bit_vector(2 downto 0)
      );
     end component alu_control;

    signal readData1, readData2, writeData, instruct_extended, aluB, ula_result : bit_vector(63 downto 0);
    signal ula_zero: bit;
    signal PC_in, PC_out: bit_vector(63 downto 0);
    signal plus4, pc_plus4, shiftleft_result, pcBranch: bit_vector(63 downto 0);
    signal pcsrc: bit;
    signal aluCtrl: bit_vector(3 downto 0);
    ---------------------
    -- Pipeline registers
    ---------------------
    -- IF/ID
    signal if_id_reg_i, if_id_reg_o: bit_vector(100 downto 0);
    signal if_id_imOut: bit_vector(31 downto 0);
    signal if_id_PC_out: bit_vector(63 downto 0);
    -- ID/EX
    signal id_ex_reg_i, id_ex_reg_o: bit_vector(272 downto 0);
    signal id_ex_instruct_extended, id_ex_readData2, id_ex_readData1, id_ex_PC_out: bit_vector(63 downto 0);
    signal id_ex_writeReg: bit_vector(4 downto 0);
    signal id_ex_aluCtl_inst: bit_vector(3 downto 0);
    signal id_ex_control_ex, id_ex_control_mem: bit_vector(2 downto 0);
    signal id_ex_control_wb: bit_vector(1 downto 0);
    -- EX/MEM
    signal ex_mem_reg_i, ex_mem_reg_o: bit_vector(202 downto 0);
    signal ex_mem_writeData, ex_mem_ula_result, ex_mem_pcBranch: bit_vector(63 downto 0);
    signal ex_mem_zero: bit;
    signal ex_mem_writeReg: bit_vector(4 downto 0);
    signal ex_mem_control_mem: bit_vector(2 downto 0);
    signal ex_mem_control_wb: bit_vector(1 downto 0);
    -- MEM/WB
    signal mem_wb_reg_i, mem_wb_reg_o: bit_vector(134 downto 0);
    signal mem_wb_ula_result, mem_wb_dmOut: bit_vector(63 downto 0);
    signal mem_wb_writeReg: bit_vector(4 downto 0);
    signal mem_wb_regWrite, mem_wb_memToReg: bit;

    begin

      -------------------------------------------------------------------------
      -- STAGE 1: FETCH
      -------------------------------------------------------------------------

      -- Outputs
      imAddr <= PC_out;
      
      pc_src : mux2to1
      generic map(size => 64)
      port map(
        i0 => pc_plus4, 
        i1 => ex_mem_pcBranch, 
        o => PC_in, 
        sel => pcsrc
      );

      -- constant 4 (PC = PC + 4)
      plus4 <= bit_vector(to_unsigned(4, 64));

      somador_PC_plus4 : alu
        port map(
          A => PC_out, 
          B => plus4, 
          F => pc_plus4, 
          S => "0010", -- add 
          Z => open,
          Ov => open,
          Co => open
       );

      programCounter : PC 
         generic map(size => 64)
         port map(
            r => reset, 
            clk => clock, 
            i => PC_in, 
            o => PC_out
         );


      -------------------------------------------------------------------------
      -- IF/ID
      -------------------------------------------------------------------------

      -- input
      if_id_reg_i(31 downto 0) <= imOut;
      if_id_reg_i(95 downto 32) <= PC_out;

      if_id: reg
       generic map(
        size => 101
        )
       port map(
        en => '1', 
        r => '0', 
        clk => clock, 
        i => if_id_reg_i, 
        o => if_id_reg_o
        );
        
        -- outputs
        if_id_imOut <= if_id_reg_o(31 downto 0);
        if_id_PC_out <= if_id_reg_o(95 downto 32);

      -------------------------------------------------------------------------
      -- STAGE 2: DECODE
      -------------------------------------------------------------------------
      
      -- Outputs
      opcode <= if_id_imOut(6 downto 0);

      registerFile : regfile
          generic map(reg_n => 32, word_s => 64)
          port map(
            clock => clock, 
            reset => reset, 
            regWrite => mem_wb_regWrite, 
            rr1 => if_id_imOut(19 downto 15), 
            rr2 => if_id_imOut(24 downto 20), 
            wr => mem_wb_writeReg, 
            d => writeData, 
            q1 => readData1, 
            q2 => readData2
          );

      signExtension_unit : signExtend
          port map(
             i => if_id_imOut, 
             o => instruct_extended
          );

      -------------------------------------------------------------------------
      -- ID/EX
      -------------------------------------------------------------------------

      -- input
      id_ex_reg_i(4 downto 0) <= if_id_imOut(11 downto 7);
      id_ex_reg_i(8 downto 5) <= if_id_imOut(30) & if_id_imOut(14 downto 12);
      id_ex_reg_i(72 downto 9) <= instruct_extended;
      id_ex_reg_i(136 downto 73) <= readData2;
      id_ex_reg_i(200 downto 137) <= readData1;
      id_ex_reg_i(264 downto 201) <= if_id_PC_out;
      id_ex_reg_i(267 downto 265) <= aluOp & aluSrc; 
      id_ex_reg_i(270 downto 268) <= branch & memRead & memWrite;
      id_ex_reg_i(272 downto 271) <= regWrite & memToReg;

      id_ex: reg
        generic map(
          size => 273
        )
        port map(
          en => '1', 
          r => '0', 
          clk => clock, 
          i => id_ex_reg_i, 
          o => id_ex_reg_o
        );

        -- outputs
        id_ex_writeReg <= id_ex_reg_o(4 downto 0);
        id_ex_aluCtl_inst <= id_ex_reg_o(8 downto 5);
        id_ex_instruct_extended <= id_ex_reg_o(72 downto 9);
        id_ex_readData2 <= id_ex_reg_o(136 downto 73);
        id_ex_readData1 <= id_ex_reg_o(200 downto 137);
        id_ex_PC_out <= id_ex_reg_o(264 downto 201);
        id_ex_control_ex <= id_ex_reg_o(267 downto 265);
        id_ex_control_mem <= id_ex_reg_o(270 downto 268);
        id_ex_control_wb <= id_ex_reg_o(272 downto 271);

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

      ula : alu
        port map(
          A => id_ex_readData1, 
          B => aluB, 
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

        alucontrol_uc: aluControl
         port map(
          aluOp => id_ex_control_ex(2 downto 1), 
          aluCtrl => aluCtrl, 
          i_30 => id_ex_aluCtl_inst(3), 
          func3 => id_ex_aluCtl_inst(2 downto 0)
          );

      -------------------------------------------------------------------------
      -- EX/MEM
      -------------------------------------------------------------------------

      -- input
      ex_mem_reg_i(4 downto 0) <= id_ex_writeReg;
      ex_mem_reg_i(68 downto 5) <= id_ex_readData2;
      ex_mem_reg_i(132 downto 69) <= ula_result;
      ex_mem_reg_i(133) <= ula_zero;
      ex_mem_reg_i(197 downto 134) <= pcBranch;
      ex_mem_reg_i(200 downto 198) <= id_ex_control_mem;
      ex_mem_reg_i(202 downto 201) <= id_ex_control_wb;

      ex_mem: reg
        generic map(
          size => 203
        )
        port map(
          en => '1', 
          r => '0', 
          clk => clock, 
          i => ex_mem_reg_i, 
          o => ex_mem_reg_o
        );

        -- outputs
        ex_mem_writeReg <= ex_mem_reg_o(4 downto 0);
        ex_mem_writeData <= ex_mem_reg_o(68 downto 5);
        ex_mem_ula_result <= ex_mem_reg_o(132 downto 69);
        ex_mem_zero <= ex_mem_reg_o(133);
        ex_mem_pcBranch <= ex_mem_reg_o(197 downto 134);
        ex_mem_control_mem <= ex_mem_reg_o(200 downto 198);
        ex_mem_control_wb <= ex_mem_reg_o(202 downto 201);

      -------------------------------------------------------------------------
      -- STAGE 4: MEMORY
      -------------------------------------------------------------------------
      
      pcsrc   <= ex_mem_zero and ex_mem_control_mem(2);

      -- Outputs
      dmMemRead  <= ex_mem_control_mem(1);
      dmMemWrite <= ex_mem_control_mem(0);
      dmAddr <= ex_mem_ula_result;
      dmIn   <= ex_mem_writeData;
      -- ex_mem_pcBranch goes to pcsrc mux2to1

      -------------------------------------------------------------------------
      -- MEM/WB
      -------------------------------------------------------------------------

      -- input
      mem_wb_reg_i(4 downto 0) <= ex_mem_writeReg;
      mem_wb_reg_i(68 downto 5) <= ex_mem_ula_result;
      mem_wb_reg_i(132 downto 69) <= dmOut;
      mem_wb_reg_i(134 downto 133) <= ex_mem_control_wb;

      mem_wb: reg
        generic map(
          size => 135
        )
        port map(
          en => '1', 
          r => '0', 
          clk => clock, 
          i => mem_wb_reg_i, 
          o => mem_wb_reg_o
        );

        -- outputs
        mem_wb_writeReg <= mem_wb_reg_o(4 downto 0);
        mem_wb_ula_result <= mem_wb_reg_o(68 downto 5);
        mem_wb_dmOut <= mem_wb_reg_o(132 downto 69);
        mem_wb_regWrite <= mem_wb_reg_o(133);
        mem_wb_memToReg <= mem_wb_reg_o(134);

      -------------------------------------------------------------------------
      -- STAGE 5: WRITE BACK
      -------------------------------------------------------------------------
        
      mem_To_Reg : mux2to1
         generic map(size => 64)
         port map(
            i0 => mem_wb_ula_result,
            i1 => mem_wb_dmOut, 
            o => writeData, 
            sel => mem_wb_memToReg   
         );     
        
end architecture processor_df_arc;