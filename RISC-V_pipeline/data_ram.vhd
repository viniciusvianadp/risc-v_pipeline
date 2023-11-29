library IEEE;
use IEEE.numeric_bit.all;
use ieee.numeric_bit_unsigned.all;
entity data_ram is
    Port ( I_clk : in  bit;
           I_we : in  bit;
           I_addr : in  bit_VECTOR (63 downto 0);
           I_data : in  bit_VECTOR (63 downto 0);
           O_data : out  bit_VECTOR (63 downto 0)
);
end data_ram;

architecture Behavioral of data_ram is
  type store_data is array (0 to 32) of bit_vector(63 downto 0);
   signal dt_ram: store_data := (
    to_bit_vector(5, 64), --5
    to_bit_vector(1, 64), --1
    to_bit_vector(10, 64), --a
    to_bit_vector(255, 64), --ff
    to_bit_vector(9, 64), --9
    to_bit_vector(7, 64), --7
    to_bit_vector(14, 64), --e
    others => (others => '0')
    );
begin

  process (I_clk)
  begin
    if rising_edge(I_clk) then
      if (I_we = '1') then
        dt_ram(to_integer(unsigned(I_addr(63 downto 0)))) <= I_data;
      else
        O_data <= dt_ram(to_integer(unsigned(I_addr(63 downto 0))));
      end if;
    end if;
  end process;

end Behavioral;