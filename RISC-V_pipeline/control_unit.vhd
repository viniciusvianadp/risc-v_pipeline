entity control_unit is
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
   end entity;
   
   architecture control_unit_arc of control_unit is
     begin
       aluOp <= "10" when opcode="0110011" else -- "add", "sub"
                "00" when (opcode="0000011" or opcode="0100011") else -- "ld" or "sd"
                "01" when opcode="1100011"; -- "beq"

       aluSrc <= '0' when (opcode="0110011" or opcode="1100011") else -- "add", "sub" or "beq"
                 '1' when (opcode="0000011" or opcode="0100011"); -- "ld" or "sd"

       memToReg <= '0' when opcode="0110011" else -- "add", "sub"
                   '1' when opcode="0000011"; -- "ld"
                   -- 'X' when "sd" or "beq"

       regWrite <= '1' when (opcode="0110011" or opcode="0000011") else -- "add", "sub" or "ld"
                   '0' when (opcode="0100011" or opcode="1100011"); -- "sd" or "beq"

       memRead <= '1' when opcode="0000011" else -- "ld"
                  '0' when (opcode="0110011" or opcode="0100011" or opcode="1100011"); -- "add", "sub" or "sd" or "beq"

       memWrite <= '0' when (opcode="0110011" or opcode="0000011" or opcode="1100011") else -- "add", "sub" or "ld" or "beq"
                   '1' when opcode="0100011"; -- "sd"

       branch <=  '0' when  (opcode="0110011" or opcode="0000011" or opcode="0100011") else -- "add", "sub" or "ld" or "sd"
                  '1' when opcode="1100011"; -- "beq

   end architecture control_unit_arc;