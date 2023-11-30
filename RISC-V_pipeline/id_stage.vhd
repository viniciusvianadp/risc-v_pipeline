library IEEE;
use IEEE.numeric_bit.all;
use IEEE.math_real.all;

entity id_stage is
    port(
        clock : in bit;
        reset : in bit;
        -- possible r1, r2 bypasses
        mem_wb_writeData : in bit_vector(63 downto 0);
        ex_mem_ula_result : in bit_vector(63 downto 0);
        -- to forwarding unit and/or hazard detection unit
        ex_mem_registerRd : in bit_vector(4 downto 0);
        ex_mem_regWrite : in bit;
        ex_mem_memRead  : in bit;
        mem_wb_regWrite : in bit;
        mem_wb_writeReg : in bit_vector(4 downto 0);
        --
        if_id_imOut : in bit_vector(31 downto 0);
        if_id_PC_out : in bit_vector(63 downto 0);
        readData1 : out bit_vector(63 downto 0);
        readData2 : out bit_vector(63 downto 0);
        writeData : in bit_vector(63 downto 0);
        id_ex_memRead : in bit;
        id_ex_registerRd : in bit_vector(4 downto 0);
        if_id_write : out bit;
        pc_write : out bit;
        pcBranch : out bit_vector(63 downto 0);
        pcSrc : out bit;
        instruct_extended : out bit_vector(63 downto 0);
        id_ex_control_mux_o : out bit_vector(7 downto 0)
    );
end entity;


architecture id_arc of id_stage is
    component signExtend is
        port(
            i: in  bit_vector(31 downto 0); -- input
            o: out bit_vector(63 downto 0) -- output
        );
    end component signExtend;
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
    component hazard_detection_unit is
        port (
          id_ex_memRead : in bit;
          id_ex_registerRd : in bit_vector(4 downto 0);
          if_id_rs1 : in bit_vector(4 downto 0);
          if_id_rs2 : in bit_vector(4 downto 0);
          if_id_opcode : in bit_vector(6 downto 0);
          ex_mem_memRead : in bit;
          ex_mem_registerRd : in bit_vector(4 downto 0);
          if_id_write : out bit;
          pc_write: out bit;
          control_sel : out bit
        );
    end component;
    component control_unit is
        port (
           -- To datapath
           branch: out bit;
           memRead: out bit;
           memToReg: out bit;
           aluOp: out bit_vector(1 downto 0);
           memWrite: out bit;
           aluSrc: out bit;
           regWrite: out bit;
           -- From datapath
           opcode: in bit_vector(6 downto 0)
        );
    end component;
    component mux2to1 is
        generic(
          size : natural := 64
          );
          port(
              i0, i1: in bit_vector (size-1 downto 0);
              o : out bit_vector (size-1 downto 0);
              sel : in bit
          );
      end component;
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
    component equality_checker is
        generic (
            size : positive := 2
        );
        port (
            input1 : in  bit_vector(size-1 downto 0);
            input2 : in  bit_vector(size-1 downto 0);
            result : out bit
        );
    end component equality_checker;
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

    signal control_sel : bit;
    signal s_branch, s_memRead, s_memToReg, s_memWrite, s_aluSrc, s_regWrite : bit;
    signal s_aluOp : bit_vector(1 downto 0);
    signal id_ex_control_mux_i : bit_vector(7 downto 0);
    signal s_instruct_extended : bit_vector(63 downto 0);
    signal shiftleft_result : bit_vector(63 downto 0);
    signal s_readData1, s_readData2 : bit_vector(63 downto 0);
    signal s_zero : bit;
    signal forwardA, forwardB : bit_vector(1 downto 0);
    signal forwarding_rr1, forwarding_rr2 : bit_vector(63 downto 0);
    signal s_id_ex_control_mux_o : bit_vector(7 downto 0);
    signal s_forwardA, s_forwardB : bit_vector(1 downto 0);

  begin

     -------------------------------------------------------------------------
      -- STAGE 2: DECODE
      -------------------------------------------------------------------------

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
            q1 => s_readData1, 
            q2 => s_readData2
          );

      signExtension_unit : signExtend
          port map(
             i => if_id_imOut, 
             o => s_instruct_extended
          );

      hazard_detection : hazard_detection_unit
            port map(
                ex_mem_memRead => ex_mem_memRead,
                ex_mem_registerRd => ex_mem_registerRd,
                if_id_opcode => if_id_imOut(6 downto 0),
                id_ex_memRead => id_ex_memRead, 
                id_ex_registerRd => id_ex_registerRd, 
                if_id_rs1 => if_id_imOut(19 downto 15), 
                if_id_rs2 => if_id_imOut(24 downto 20), 
                if_id_write => if_id_write, 
                pc_write => pc_write, 
                control_sel => control_sel
            );
        
      control : control_unit
            port map(
                branch => s_branch, 
                memRead => s_memRead, 
                memToReg => s_memToReg, 
                aluOp => s_aluOp, 
                memWrite => s_memWrite, 
                aluSrc => s_aluSrc, 
                regWrite => s_regWrite, 
                opcode => if_id_imOut(6 downto 0)
            );

    -- control signals
    id_ex_control_mux_i <= s_regWrite & s_memToReg & s_branch & s_memRead & s_memWrite & s_aluOp & s_aluSrc;

    stall_mux: mux2to1
      generic map(
        size => 8
      )
      port map(
        i0 => id_ex_control_mux_i,
        i1 => "00000000",
        o => s_id_ex_control_mux_o,
        sel => control_sel
      );

    somador_PCbranch : alu
      port map(
        A => if_id_PC_out, 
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
        i => s_instruct_extended, 
        o => shiftleft_result
    );

    equality : equality_checker
      generic map(
        size => 64
      )
      port map(
        input1 => forwarding_rr1, 
        input2 => forwarding_rr2, 
        result => s_zero
      );

    -- AND
    pcSrc <= s_zero and s_id_ex_control_mux_o(5);
    
    -- forwarding unit
    forwarding: forwarding_unit
        port map(
          ex_mem_registerRd => ex_mem_registerRd,
          ex_mem_regWrite => ex_mem_regWrite,
          mem_wb_registerRd => mem_wb_writeReg,
          mem_wb_regWrite => mem_wb_regWrite,
          rs1 => if_id_imOut(19 downto 15),
          rs2 => if_id_imOut(24 downto 20),
          forwardA => s_forwardA,
          forwardB => s_forwardB
       );

      -- forwardA and forwardB will only be used if the instruction is a beq
      forwardA <= s_forwardA  when (if_id_imOut(6 downto 0) = "1100011") else "00";
      forwardB <= s_forwardB  when (if_id_imOut(6 downto 0) = "1100011") else "00";

      rr1_sel : mux4to1
        generic map(
          size => 64
        )
        port map(
          i0 => s_readData1,
          i1 => mem_wb_writeData,
          i2 => ex_mem_ula_result, 
          i3 => (others => '0'),
          sel => forwardA,
          o => forwarding_rr1
       );

      rr2_sel : mux4to1
        generic map(
          size => 64
        )
        port map(
          i0 => s_readData2,
          i1 => mem_wb_writeData,
          i2 => ex_mem_ula_result, 
          i3 => (others => '0'),
          sel => forwardB,
          o => forwarding_rr2
       );

    -- Outputs
    instruct_extended <= s_instruct_extended;
    readData1 <= forwarding_rr1;
    readData2 <= forwarding_rr2;
    id_ex_control_mux_o <= s_id_ex_control_mux_o;
end architecture;