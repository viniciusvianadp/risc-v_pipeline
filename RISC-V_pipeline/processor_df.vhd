library IEEE;
use IEEE.numeric_bit.all;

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
    component reg is
      generic(
      size : natural := 64
      );
      port (
          en, r, clk: in bit;
          i : in bit_vector (size-1 downto 0);
          o : out bit_vector (size-1 downto 0)
      );
     end component reg;
     component if_stage is
      port(
        -- Inputs
        clock : in bit;
        reset : in bit;
        pcBranch : in bit_vector(63 downto 0);
        pcWrite : in bit;
        pcsrc : in bit;
        -- Outputs
        pcOut : out bit_vector(63 downto 0)
      );
    end component if_stage;
    component id_stage is
      port(
        clock : in bit;
        reset : in bit;
        mem_wb_regWrite : in bit;
        mem_wb_writeReg : in bit_vector(4 downto 0);
        if_id_imOut : in bit_vector(31 downto 0);
        readData1 : out bit_vector(63 downto 0);
        readData2 : out bit_vector(63 downto 0);
        writeData : in bit_vector(63 downto 0);
        id_ex_memRead : in bit;
        id_ex_registerRd : in bit_vector(4 downto 0);
        if_id_write : out bit;
        pc_write : out bit;
        control_sel : out bit;
        opcode : out bit_vector(6 downto 0);
        instruct_extended : out bit_vector(63 downto 0)
    );
    end component id_stage;
    component ex_stage is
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
    end component ex_stage;
    component mem_stage is
      port(
          -- Inputs
          ex_mem_zero : in bit;
          ex_mem_control_mem : in bit_vector(2 downto 0);
          ex_mem_ula_result : in bit_vector(63 downto 0);
          ex_mem_writeData : in bit_vector(63 downto 0);
          -- Outputs
          pcsrc : out bit;
          dmMemRead : out bit;
          dmMemWrite : out bit;
          dmAddr : out bit_vector(63 downto 0);
          dmIn : out bit_vector(63 downto 0)
      );
    end component;
    component wb_stage is
      port(
          -- inputs
          mem_wb_ula_result : in bit_vector(63 downto 0);
          mem_wb_dmOut : in bit_vector(63 downto 0);
          mem_wb_memToReg : in bit;
          -- outputs
          writeData : out bit_vector(63 downto 0)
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

    signal readData1, readData2, writeData, instruct_extended, ula_result : bit_vector(63 downto 0);
    signal ula_zero: bit;
    signal PC_out: bit_vector(63 downto 0);
    signal pcBranch: bit_vector(63 downto 0);
    signal pcsrc: bit;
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
    -- hazard control unit
    signal if_id_write, PC_write, control_sel: bit;
    signal id_ex_control_mux_i, id_ex_control_mux_o: bit_vector(7 downto 0);

    begin

      -------------------------------------------------------------------------
      -- STAGE 1: FETCH
      -------------------------------------------------------------------------

      fetch: if_stage
        port map(
          clock => clock,
          reset => reset,
          pcBranch => pcBranch,
          pcWrite => PC_write,
          pcsrc => pcsrc,
          pcOut => PC_out
        );

      -- Output
      imAddr <= PC_out;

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
        en => if_id_write, 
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
      
      decode: id_stage
        port map(
          clock => clock,
          reset => reset,
          mem_wb_regWrite => mem_wb_regWrite,
          mem_wb_writeReg => mem_wb_writeReg,
          if_id_imOut => if_id_imOut,
          readData1 => readData1,
          readData2 => readData2,
          writeData => writeData,
          id_ex_memRead => id_ex_control_mem(1),
          id_ex_registerRd => id_ex_writeReg,
          if_id_write => if_id_write,
          pc_write => PC_write,
          control_sel => control_sel,
          opcode => opcode,
          instruct_extended => instruct_extended
        );

      -- control signals
      id_ex_control_mux_i <= regWrite & memToReg & branch & memRead & memWrite & aluOp & aluSrc;

      stall_mux: mux2to1
        generic map(
          size => 8
        )
        port map(
          i0 => '0' & '0' & '0' & '0' & '0' & '0' & '0' & '0',
          i1 => "00000000",
          o => id_ex_control_mux_o,
          sel => control_sel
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
      id_ex_reg_i(267 downto 265) <= id_ex_control_mux_o(2 downto 0); 
      id_ex_reg_i(270 downto 268) <= id_ex_control_mux_o(5 downto 3);
      id_ex_reg_i(272 downto 271) <= id_ex_control_mux_o(7 downto 6);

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

      execute: ex_stage
        port map(
          -- inputs
          id_ex_readData1 => id_ex_readData1,
          id_ex_readData2 => id_ex_readData2,
          id_ex_instruct_extended => id_ex_instruct_extended,
          id_ex_control_ex => id_ex_control_ex,
          id_ex_aluCtl_inst => id_ex_aluCtl_inst,
          id_ex_PC_out => id_ex_PC_out,
          ex_mem_registerRd => ex_mem_writeReg,
          ex_mem_regWrite => ex_mem_control_wb(1),
          ex_mem_ula_result => ex_mem_ula_result,
          mem_wb_registerRd => mem_wb_writeReg,
          mem_wb_regWrite => mem_wb_regWrite,
          mem_wb_writeData => writeData,
          rs1 => id_ex_instruct_extended(19 downto 15),
          rs2 => id_ex_instruct_extended(24 downto 20),
          -- outputs
          pcBranch => pcBranch,
          ula_result => ula_result,
          ula_zero => ula_zero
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
      
      memory: mem_stage
        port map(
          -- Inputs
          ex_mem_zero => ex_mem_zero,
          ex_mem_control_mem => ex_mem_control_mem,
          ex_mem_ula_result => ex_mem_ula_result,
          ex_mem_writeData => ex_mem_writeData,
          -- Outputs
          pcsrc => pcsrc,
          dmMemRead => dmMemRead,
          dmMemWrite => dmMemWrite,
          dmAddr => dmAddr,
          dmIn => dmIn
        );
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
        mem_wb_memToReg <= mem_wb_reg_o(133);
        mem_wb_regWrite <= mem_wb_reg_o(134);

      -------------------------------------------------------------------------
      -- STAGE 5: WRITE BACK
      -------------------------------------------------------------------------
        
      write_back: wb_stage
        port map(
          -- inputs
          mem_wb_ula_result => mem_wb_ula_result,
          mem_wb_dmOut => mem_wb_dmOut,
          mem_wb_memToReg => mem_wb_memToReg,
          -- outputs
          writeData => writeData
        );    
        
end architecture processor_df_arc;