entity zflag is
    generic (bits: natural := 8);
    port (A: in bit_vector (bits-1 downto 0);
          R: out bit);
  end entity; 
  
 architecture zflag_arc of zflag is
    component checkflag is
      port (A,B: in bit;
            Y  : out bit);
    end component;
    
    signal Y : bit_vector (bits-1 downto 0);
 
   begin
    checkZFlag: for i in 0 to bits-1 generate
                 lsb: if i=0 generate
                 checkflag_0 : checkflag port map(A(i),'0',Y(i));
             end generate;
             msb: if i>0 generate
                 checkflag_i: checkflag port map(A(i), Y(i-1), Y(i));
             end generate;
     end generate;
     R <= not(Y(bits-1));
  end architecture;