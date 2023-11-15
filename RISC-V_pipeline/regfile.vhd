library IEEE;
use IEEE.math_real.all;
use IEEE.numeric_bit.all;

entity regfile is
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
end regfile;

architecture regfile_arc of regfile is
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

    type rf_tipo is array (0 to reg_n-1) of bit_vector (word_s-1 downto 0);
    signal register_output : rf_tipo;
    signal register_enable: bit_vector(reg_n-2 downto 0);
    signal zero: bit_vector(word_s-1 downto 0);

    begin
        q1 <= register_output(to_integer(unsigned(rr1)));
        q2 <= register_output(to_integer(unsigned(rr2)));

        zero <= (others => '0');

        process(wr, regWrite)
        begin
                for i in 0 to reg_n-2 loop
                    if (i = (to_integer(unsigned(wr)))) and regWrite='1' then
                          register_enable(i) <= '1';
                    else register_enable(i) <= '0';    
                    end if;
                end loop;
        end process;

        registers: for i in 0 to reg_n-2 generate
        reg_i : reg
          generic map(size => word_s)
          port map(register_enable(i), reset, clock, d, register_output(i));
        end generate;
        last_reg : reg
          generic map(size => word_s)
          port map('0', reset, clock, zero, register_output(reg_n-1));

end architecture regfile_arc;