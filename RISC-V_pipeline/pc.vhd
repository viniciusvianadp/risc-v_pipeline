entity PC is
    generic(
        size : natural := 32
    );
    port (
        r, clk: in bit;
        i : in bit_vector (size-1 downto 0);
        o : out bit_vector (size-1 downto 0)
    );
end PC;

architecture PC_arc of PC is
    begin 
      process(r, clk)
       begin
         if r = '1' then
            for index in 0 to size-1 loop
                o(index) <= '0';
            end loop;
         elsif r = '0' then
            if clk'event and clk = '1' then
                o <= i;
            end if;
         end if;
    end process;
end PC_arc;