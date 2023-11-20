entity ula1b is
    port(
        a, b : in bit;
        result : out bit;
        Ainvert, Binvert, Ci : in bit;
        operation: in bit_vector(1 downto 0);
        Co: out bit 
    );
end entity ula1b;    

architecture ula1b_arc of ula1b is
    component mux4to1_1bit is
        port(
            i0, i1, i2, i3: in bit;
            sel: in bit_vector(1 downto 0);
            o: out bit
        );
    end component mux4to1_1bit;

    signal soma, and_op, or_op: bit;
    signal a_int, b_int: bit;

    begin
        a_int <= a when Ainvert='0' else
                 (not a);
        b_int <= b when Binvert='0' else
                 (not b);

        and_op <= a_int and b_int;
        or_op <= a_int or b_int;

        soma <= (a_int and b_int and Ci) or (a_int and (not b_int) and (not Ci)) or
                ((not a_int) and b_int and (not Ci)) or ((not a_int) and (not b_int) and Ci); 
        Co <= (a_int and b_int) or (a_int and Ci) or (b_int and Ci);        

        aluop: mux4to1_1bit
         port map(and_op, or_op, soma, b , operation, result);
    end architecture ula1b_arc; 