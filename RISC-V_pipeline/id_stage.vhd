library IEEE;
use IEEE.numeric_bit.all;
use IEEE.math_real.all;

entity id_stage is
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
            if_id_write : out bit;
            pc_write: out bit;
            control_sel : out bit;
        );
    end component;

  begin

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

      hazard_detection : hazard_detection_unit
            port map(
                id_ex_memRead => id_ex_memRead, 
                id_ex_registerRd => id_ex_registerRd, 
                if_id_rs1 => if_id_imOut(19 downto 15), 
                if_id_rs2 => if_id_imOut(24 downto 20), 
                if_id_write => if_id_write, 
                pc_write => pc_write, 
                control_sel => control_sel
            );
    
end architecture;