library IEEE;
use IEEE.numeric_bit.all;

ENTITY tb_processor IS
END tb_processor;
 
ARCHITECTURE testbench OF tb_processor IS 
    
    component processor is
        port(
        -- Common
        clock : in bit;
        reset : in bit;
        -- IM interface
        imAddr: out bit_vector(63 downto 0);
        imOut:  in bit_vector(31 downto 0);
        -- DM interface
        dmMemRead: out bit;
        dmMemWrite: out bit;
        dmAddr: out bit_vector(63 downto 0);
        dmIn:   out bit_vector(63 downto 0);
        dmOut:  in bit_vector(63 downto 0)
        );
    end component;

    component instruction_ram is
        Port ( I_clk : in  bit;
               I_we : in  bit;
               I_addr : in  bit_VECTOR (63 downto 0);
               I_data : in  bit_VECTOR (31 downto 0);
               O_data : out  bit_VECTOR (31 downto 0));
    end component;

    component data_ram is
        Port ( I_clk : in  bit;
               I_write : in  bit;
               I_read : in bit;
               I_addr : in  bit_VECTOR (63 downto 0);
               I_data : in  bit_VECTOR (63 downto 0);
               O_data : out  bit_VECTOR (63 downto 0));
    end component;

    --Inputs
    signal clk : bit := '0';
    signal reset : bit := '0';
    signal imOut : bit_vector(31 downto 0);
    signal dmOut : bit_vector(63 downto 0);

    --Outputs
    signal imAddr : bit_vector(63 downto 0);
    signal dmMemRead : bit;
    signal dmMemWrite : bit;
    signal dmAddr : bit_vector(63 downto 0);
    signal dmIn : bit_vector(63 downto 0);

    -- Clock period definitions
    constant clk_period : time := 10 ns;

BEGIN
    

    proc: processor PORT MAP 
    (
        clock => clk,
        reset => reset,
        imAddr => imAddr,
        imOut => imOut,
        dmMemRead => dmMemRead,
        dmMemWrite => dmMemWrite,
        dmAddr => dmAddr,
        dmIn => dmIn,
        dmOut => dmOut
    );

    instr: instruction_ram PORT MAP 
    (
        I_clk => clk,
        I_we => '0',
        I_addr => imAddr,
        I_data => X"00000000",
        O_data => imOut
    );

    data: data_ram PORT MAP 
    (
        I_clk => clk,
        I_write => dmMemWrite,
        I_read => dmMemRead,
        I_addr => dmAddr,
        I_data => dmIn,
        O_data => dmOut
    );

   -- Clock process definitions
    clk_process : process
    begin
        clk <= '0';
        wait for clk_period/2;
        clk <= '1';
        wait for clk_period/2;
    end process;

   -- Stimulus process
    stim_proc: process
    begin  
        reset <= '1';
        wait for 1 ps;
        reset <= '0';
        -- insert stimulus here 
        wait for clk_period*100;
        report "simulation finished successfully" severity FAILURE;
    end process;

END;