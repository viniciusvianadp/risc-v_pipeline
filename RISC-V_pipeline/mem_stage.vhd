entity mem_stage is
    port(
        -- Inputs
        ex_mem_zero : in bit;
        ex_mem_control_mem : in bit_vector(2 downto 0);
        ex_mem_ula_result : in bit_vector(63 downto 0);
        ex_mem_writeData : in bit_vector(63 downto 0);
        -- Outputs
        pcsrc : out bit;
        dmMemRead : out bit;
        dmMemWrite : out bit;
        dmAddr : out bit_vector(63 downto 0);
        dmIn : out bit_vector(63 downto 0)
    );
end entity;

architecture mem_arc of mem_stage is
  begin

     -------------------------------------------------------------------------
      -- STAGE 4: MEMORY
      -------------------------------------------------------------------------
      
      pcsrc   <= ex_mem_zero and ex_mem_control_mem(2);

      -- Outputs
      dmMemRead  <= ex_mem_control_mem(1);
      dmMemWrite <= ex_mem_control_mem(0);
      dmAddr <= ex_mem_ula_result;
      dmIn   <= ex_mem_writeData;

end architecture;