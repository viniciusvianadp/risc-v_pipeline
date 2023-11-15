entity shiftleft1 is
    generic(
      ws: natural := 64); -- word size
    port(
      i: in  bit_vector(ws-1 downto 0); -- input
      o: out bit_vector(ws-1 downto 0)  -- output
    );
end shiftleft1;

architecture shiftleft1_arc of shiftleft1 is
    begin
        o <= i(ws-2 downto 0) & '0';
    end architecture shiftleft1_arc;