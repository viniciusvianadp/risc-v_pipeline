entity mux2to1 is
    generic(
        size : natural := 64
        );
        port(
            i0, i1: in bit_vector (size-1 downto 0);
        o : out bit_vector (size-1 downto 0);
        sel : in bit
        );
end mux2to1;

architecture mux2to1_arc of mux2to1 is
    begin
        o <= i0 when sel='0' else
        i1;
end mux2to1_arc;