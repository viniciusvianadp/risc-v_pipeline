entity mux4to1_1bit is
    port(
        i0, i1, i2, i3: in bit;
        sel: in bit_vector(1 downto 0);
        o: out bit
    );
end mux4to1_1bit;

architecture mux4to1_1bit_arc of mux4to1_1bit is
    begin
        o <= i0 when sel = "00" else
             i1 when sel = "01" else
             i2 when sel = "10" else
             i3;
end mux4to1_1bit_arc;