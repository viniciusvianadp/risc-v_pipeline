entity hazard_detection_unit is
    port (
        id_ex_memRead : in bit;
        id_ex_registerRd : in bit_vector(4 downto 0);
        if_id_rs1 : in bit_vector(4 downto 0);
        if_id_rs2 : in bit_vector(4 downto 0);
        if_id_write : out bit;
        pc_write: out bit;
        control_sel : out bit
    );
end entity;

architecture behavioral of hazard_detection_unit is

    begin
        process(id_ex_memRead, id_ex_registerRd, if_id_rs1, if_id_rs2)
            begin
                if (id_ex_memRead = '1' and (id_ex_registerRd = if_id_rs1 or id_ex_registerRd = if_id_rs2)) then
                    control_sel <= '1';
                    pc_write <= '0';
                    if_id_write <= '0';
                else
                    control_sel <= '0';
                    pc_write <= '1';
                    if_id_write <= '1';
                end if;
            end process;

end behavioral;