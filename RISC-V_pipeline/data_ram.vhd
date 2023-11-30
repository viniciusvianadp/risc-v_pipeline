library IEEE;
use IEEE.numeric_bit.all;
use ieee.numeric_bit_unsigned.all;
entity data_ram is
    Port ( I_clk : in  bit;
           I_we : in  bit;
           I_re : in bit;
           I_addr : in  bit_VECTOR (63 downto 0);
           I_data : in  bit_VECTOR (63 downto 0);
           O_data : out  bit_VECTOR (63 downto 0)
);
end data_ram;

architecture Behavioral of data_ram is
  type store_data is array (0 to (2**10) - 1) of bit_vector(63 downto 0);
   signal dt_ram: store_data := (
    0 => to_bit_vector(5, 64), --5
    8 => to_bit_vector(1, 64), --1
    16 => to_bit_vector(10, 64), --a
    24 => to_bit_vector(255, 64), --ff
    32 => to_bit_vector(9, 64), --9
    40 => to_bit_vector(7, 64), --7
    48 => to_bit_vector(14, 64), --e
    others => (others => '0')
    );
begin

  process (I_clk)
  begin
    if (I_clk'event and (I_clk = '1' or I_clk = '0')) then
      if (I_write = '1') then
        dt_ram(to_integer(unsigned(I_addr(63 downto 0)))) <= I_data;
        O_data <= I_data;
      elsif (I_we = '0' and I_re = '1') then
        O_data <= dt_ram(to_integer(unsigned(I_addr(63 downto 0))));
      end if;
    end if;
  end process;

end Behavioral;