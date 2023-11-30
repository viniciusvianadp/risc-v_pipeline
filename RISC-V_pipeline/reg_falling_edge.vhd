entity reg_falling_edge is
    generic(
        size : natural := 64
    );
    port (
        en, r, clk: in bit;
        i : in bit_vector (size-1 downto 0);
        o : out bit_vector (size-1 downto 0)
    );
end reg_falling_edge;

architecture reg_falling_arc of reg_falling_edge is
    begin 
      process(r, clk)
       begin
         if r = '1' then
            for index in 0 to size-1 loop
                o(index) <= '0';
            end loop;
         elsif r = '0' and en = '1' then
            if clk'event and clk = '0' then
                o <= i;
            end if;
         end if;
    end process;
end architecture reg_falling_arc; 