entity forwarding_unit is
    port(
        ex_mem_registerRd : in bit_vector(4 downto 0);
        ex_mem_regWrite : in bit;
        mem_wb_registerRd : in bit_vector(4 downto 0);
        mem_wb_regWrite : in bit;
        rs1: in bit_vector(4 downto 0);
        rs2: in bit_vector(4 downto 0);
        forwardA: out bit_vector(1 downto 0);
        forwardB: out bit_vector(1 downto 0)
    );
end entity;

architecture behavioral of forwarding_unit is
begin
    process(ex_mem_regWrite, ex_mem_registerRd, mem_wb_registerRd, mem_wb_regWrite, rs1, rs2)
    begin
        if (ex_mem_regWrite = '1' and ex_mem_registerRd /= "00000" and ex_mem_registerRd = rs1) then
            forwardA <= "10";
        elsif (mem_wb_regWrite = '1' and mem_wb_registerRd /= "00000" and mem_wb_registerRd = rs1) and 
              not(ex_mem_regWrite = '1' and ex_mem_registerRd /= "00000" and ex_mem_registerRd = rs1) then
            forwardA <= "01";
        else
            forwardA <= "00";
        end if;

        if (ex_mem_regWrite = '1' and ex_mem_registerRd /= "00000" and ex_mem_registerRd = rs2) then
            forwardB <= "10";
        elsif (mem_wb_regWrite = '1' and mem_wb_registerRd /= "00000" and mem_wb_registerRd = rs2) and
              not(ex_mem_regWrite = '1' and ex_mem_registerRd /= "00000" and ex_mem_registerRd = rs2) then
            forwardB <= "01";
        else
            forwardB <= "00";
        end if;
    end process;
end architecture;