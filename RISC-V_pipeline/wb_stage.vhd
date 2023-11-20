entity wb_stage is
    port(
        -- inputs
        mem_wb_ula_result : in bit_vector(63 downto 0);
        mem_wb_dmOut : in bit_vector(63 downto 0);
        mem_wb_memToReg : in bit;
        -- outputs
        writeData : out bit_vector(63 downto 0)
    );
end entity;

architecture wb_arc of wb_stage is
    component mux2to1 is
        generic(
            size : natural := 64
        );
        port(
            i0, i1: in bit_vector (size-1 downto 0);
            o : out bit_vector (size-1 downto 0);
            sel : in bit
        );
    end component mux2to1;
    
  begin

     -------------------------------------------------------------------------
      -- STAGE 5: WRITE BACK
      -------------------------------------------------------------------------
        
      mem_To_Reg : mux2to1
         generic map(size => 64)
         port map(
            i0 => mem_wb_ula_result,
            i1 => mem_wb_dmOut, 
            o => writeData, 
            sel => mem_wb_memToReg   
         );    

end architecture;