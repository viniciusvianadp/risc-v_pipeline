library IEEE;
use IEEE.numeric_bit.all;

entity signExtend is
    port(
        i: in  bit_vector(31 downto 0); -- input
        o: out bit_vector(63 downto 0) -- output
    );
end signExtend;

architecture signExtend_arc of signExtend is
    signal sd_immediate: bit_vector(11 downto 0);
    signal beq_immediate: bit_vector(11 downto 0);

    begin
        sd_immediate <= i(31 downto 25) & i(11 downto 7);
        beq_immediate <= i(31) & i(7) & i(30 downto 25) & i(11 downto 8);

        o <= bit_vector(resize(signed(i(31 downto 20)), 64)) when i(6 downto 0) = "0000011" else -- "ld"
             bit_vector(resize(signed(sd_immediate), 64)) when i(6 downto 0) = "0100011" else -- "sd"
             bit_vector(resize(signed(beq_immediate), 64)) when i(6 downto 0) = "1100011"; -- "beq"
end architecture signExtend_arc;