library IEEE;

entity equality_checker is
    generic (
        size : positive := 2
    );
    port (
        input1 : in  bit_vector(size-1 downto 0);
        input2 : in  bit_vector(size-1 downto 0);
        result : out bit
    );
end equality_checker;

architecture behavioral of equality_checker is
begin
    process(input1, input2)
        variable xor_result : bit_vector(size-1 downto 0);
        variable or_result : bit := '0';
    begin
        -- XOR operation bit by bit
        for i in 0 to size-1 loop
            xor_result(i) := input1(i) xor input2(i);
        end loop;

        -- OR operation on all XOR results
        for i in 0 to size-1 loop
            or_result := or_result or xor_result(i);
        end loop;

        -- Output the final result (if all xor_result vector bits are 0, then the result is 1
        -- because the two input vectors are equal)
        result <= not(or_result);

    end process;
end behavioral;
