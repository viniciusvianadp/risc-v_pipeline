entity alu_control is
    port(
        aluOp: in bit_vector(1 downto 0);
        aluCtrl: out bit_vector(3 downto 0);
        func7: in bit_vector(6 downto 0);
        func3: in bit_vector(2 downto 0)
    );
   end entity;
   
   architecture alu_control_arc of alu_control is
       begin
           aluCtrl <= "0010" when aluOp = "00" else -- aluOp = "00" -> "ld" or "sd" -> operation add
                      "0110" when aluOp(0) = '1' else -- aluOp = "X1" -> "beq" -> operation sub
                      -- aluOp = "1X" -> depends on func7 and func3 fields
                      "0010" when (aluOp(1) = '1' and func7(5) = '0' and func3 = "000") else -- add
                      "0110" when (aluOp(1) = '1' and func7(5) = '1' and func3 = "000") else -- sub
                      "0000" when (aluOp(1) = '1' and func7(5) = '0' and func3 = "111") else -- and
                      "0001" when (aluOp(1) = '1' and func7(5) = '0' and func3 = "110"); -- or
   end architecture alu_control_arc;