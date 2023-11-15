entity checkflag is
    port (A,B: in bit;
          Y  : out bit);
  end entity;
  
architecture checkflag_arc of checkflag is
    begin
      Y <= A or B;
    end checkflag_arc;

    