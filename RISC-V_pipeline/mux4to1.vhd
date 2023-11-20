entity mux4to1 is
    generic(
        size : natural := 64
    );
    port(
        i0, i1, i2, i3: in bit_vector (size-1 downto 0);
        sel: in bit_vector(1 downto 0);
        o: out bit_vector (size-1 downto 0)
    );
end mux4to1;

architecture mux4to1_arc of mux4to1 is
    begin
        o <= i0 when sel = "00" else
             i1 when sel = "01" else
             i2 when sel = "10" else
             i3;
end mux4to1_arc;