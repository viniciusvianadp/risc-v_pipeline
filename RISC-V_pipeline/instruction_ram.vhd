library IEEE;
use IEEE.numeric_bit.all;

entity instruction_ram is
    Port ( I_clk : in  bit;
           I_we : in  bit;
           I_addr : in  bit_vector (63 downto 0);
           I_data : in  bit_vector (31 downto 0);
           O_data : out  bit_vector (31 downto 0));
end instruction_ram;

architecture Behavioral of instruction_ram is
  type store_instr is array (0 to (2**10) - 1) of bit_vector(31 downto 0);
   signal instr_ram: store_instr := (
    0 => "000000000000" & "00000" & "010" & "00101" & "0000011", -- ld x5, 0(x0) ; immediate 0x0 | Rs1 | Funct3 | Rd | Opcode 0x3                                                   -- 00002283                                                
    4 => "0000" & X"08" & "00000" & "010" & "00110" & "0000011", -- ld x6, 8(x0) ; Immediate 0x8 | Rs1 | Funct3 | Rd | Opcode 0x3                                                   -- 00802303
    8 => "0000000" & "00110" & "00101" & "000" & "00111" & "0110011", -- Add x7, x5, x6 ; Funct7 | Rs2 | Rs1 | Funct3 | Rd | Opcode 0x33                                            -- 006283B3
    12 => "0000" & X"28" & "00000" & "010" & "00101" & "0000011", -- Ld x5, 28(x0) ; Immediate 0x28 | Rs1 | Funct3 | Rd | Opcode 0x3                                                -- 02802283
    16 => "0000000" & "00111" & "00110" & "000" & "10100" & "1100011", -- Beq x6,x7, END ; Immediate +20 = 0 0000 0001 010(0) | Rs2 | Rs1 | Funct3 | Opcode 0x63                    -- 00730A63
    20 => "0000001" & "00111" & "00000" & "000" & "00110" & "0100011", -- Sd x7, 38(x0) ; Immediate 000000100110 | Rs2 | Rs1 | Funct3 | Opcode 0x23                                 -- 02700323
    24 => "0000" & X"18" & "00000" & "010" & "00110" & "0000011", -- Ld x6, 18(x0) ; immediate 0x18 | Rs1 | Funct3 | Rd | Opcode 0x3 : INSTRUÇÂO WRITE                              -- 01802303
    28 => "0100000" & "00101" & "00110" & "000" & "00111" & "0110011", -- Sub x7, x6,x5 ; Funct7 | Rs2 | Rs1 | Funct3 | Rd | Opcode 0x33                                            -- 405404B3
    32 => "0000000" & "00000" & "00000" & "000" & "00000" & "1100011", -- Beq x0,x0, HALT ; Immediate 0 = 0 0000 0000 000(0) | Rs2 | Rs1 | Funct3 | Opcode 0x63 : INSTRUÇÃO HALT    -- 00000063
    others => (others => '0')
    );
begin

  process (I_clk)
  begin
    if rising_edge(I_clk) then
      if (I_we = '1') then
        instr_ram(to_integer(unsigned(I_addr(63 downto 0)))) <= I_data;
      else
        O_data <= instr_ram(to_integer(unsigned(I_addr(63 downto 0))));
      end if;
    end if;
  end process;

end Behavioral;
