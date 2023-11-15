library IEEE;
use IEEE.numeric_bit.all;

entity alu is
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
end entity alu;

architecture alu_arc of alu is
    component ula1b is
        port(
            a, b : in bit;
            result : out bit;
            Ainvert, Binvert, Ci : in bit;
            operation: in bit_vector(1 downto 0);
            Co: out bit 
        );
    end component ula1b;   
    component zflag is
        generic (bits: natural := 8);
        port (A: in bit_vector (bits-1 downto 0);
              R: out bit);
      end component; 
    component ula1b_msb is
        port(
            a, b : in bit;
            result : out bit;
            Ainvert, Binvert, Ci : in bit;
            operation: in bit_vector(1 downto 0);
            Co: out bit;
            Ov: out bit
        );
    end component; 

    signal Ci_ini : bit;
    signal Co_int : bit_vector(size-1 downto 0);
    signal result_int : bit_vector(size-1 downto 0);
    signal Ov_int : bit;

    begin
        Ci_ini <= S(2);

        ula_0: ula1b port map(A(0), B(0), result_int(0), S(3), S(2), Ci_ini, S(1 downto 0), Co_int(0)); 
         ula64b : for i in 1 to size -2 generate
            ula_i : ula1b port map(A(i), B(i), result_int(i), S(3), S(2), Co_int(i - 1), S(1 downto 0), Co_int(i));
            end generate;    
         ula64bMSB : ula1b_msb
            port map(A(size-1), B(size-1), result_int(size-1), S(3), S(2), Co_int(size-2), S(1 downto 0), Co_int(size - 1), Ov_int);


          Co <= Co_int(size-1);                    

        check_Z_flag: zFlag
            generic map(bits => size)
            port map(result_int, Z);  
 
         F <= result_int;     
         Ov <= Ov_int;
end architecture alu_arc;