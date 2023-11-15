entity processor is
  port(
      clock, reset: in bit;
      -- Data Memory
      dmem_addr: out bit_vector(63 downto 0);
      dmem_dati: out bit_vector(63 downto 0);
      dmem_dato: in bit_vector(63 downto 0);
      dmem_re: out bit;
      dmem_we: out bit;
      -- Instruction Memory
      imem_addr: out bit_vector(63 downto 0);
      imem_data: in bit_vector(31 downto 0)
  );
end entity;

architecture processor_arc of processor is
    component processor_uc is
        port (
          -- To processor_df
          branch: out bit;
          memRead: out bit;
          memToReg: out bit;
          aluOp: out bit_vector(1 downto 0);
          memWrite: out bit;
          aluSrc: out bit;
          regWrite: out bit;
          -- From processor_df
          opcode: in bit_vector(6 downto 0)
        );
       end component;
       component processor_df is
        port(
          -- Common
          clock : in bit;
          reset : in bit;
          -- From Control Unit
          pcsrc: in bit;
          memToReg: in bit;
          aluSrc: in bit;
          regWrite: in bit;
          -- To Control Unit
          opcode: out bit_vector(6 downto 0);
          zero:   out bit;
          -- From ALUControl
          aluCtrl: in bit_vector(3 downto 0);
          -- To ALUControl
          func7: out bit_vector(6 downto 0);
          func3: out bit_vector(2 downto 0);
          -- IM interface
          imAddr: out bit_vector(63 downto 0);
          imOut:  in bit_vector(31 downto 0);
          -- DM interface
          dmAddr: out bit_vector(63 downto 0);
          dmIn:   out bit_vector(63 downto 0);
          dmOut:  in bit_vector(63 downto 0)
        );
      end component processor_df;
      component aluControl is
        port(
        aluOp: in bit_vector(1 downto 0);
        aluCtrl: out bit_vector(3 downto 0);
        func7: in bit_vector(6 downto 0);
        func3: in bit_vector(2 downto 0)
        );
       end component;

       signal aluOp: bit_vector(1 downto 0);
       signal aluCtrl: bit_vector(3 downto 0);
       signal opcode: bit_vector(6 downto 0);
       signal branch, memToReg, aluSrc, regWrite: bit;
       signal func7: bit_vector(6 downto 0);
       signal func3: bit_vector(2 downto 0);
       signal zero: bit;
       signal pcsrc: bit;

      begin
        alucontrol_uc: aluControl
         port map(
          aluOp => aluOp, 
          aluCtrl => aluCtrl, 
          func7 => func7, 
          func3 => func3);
         
        maincontrol_uc: processor_uc
         port map(
          branch => branch, 
          memRead => dmem_re, 
          memToReg => memToReg, 
          aluOp => aluOp,
          memWrite => dmem_we, 
          aluSrc => aluSrc, 
          regWrite => regWrite, 
          opcode => opcode
          );

        pcsrc <= (branch and zero);

        df: processor_df
         port map(
          clock => clock, 
          reset => reset, 
          pcsrc => pcsrc, 
          memToReg => memToReg, 
          aluSrc => aluSrc, 
          regWrite => regWrite, 
          opcode => opcode, 
          zero => zero, 
          aluCtrl => aluCtrl,
          func7 => func7, 
          func3 => func3, 
          imAddr => imem_addr, 
          imOut => imem_data,
          dmAddr => dmem_addr, 
          dmIn => dmem_dati, 
          dmOut => dmem_dato
        );

end architecture processor_arc;