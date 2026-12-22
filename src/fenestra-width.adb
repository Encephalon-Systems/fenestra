package body Fenestra.Width with SPARK_Mode is

   --  Ranges are sorted and disjoint: find the last range starting at or
   --  before C, and see whether it reaches C.
   function Of_Code (C : Code_Point) return Cell_Width is
      Lo : Range_Index := Range_Index'First;
      Hi : Range_Index := Range_Index'Last;
   begin
      if C < Ranges (Lo).First then
         return 1;
      end if;
      --  Invariant: Ranges (Lo).First <= C, and every range after Hi starts after C.
      while Lo < Hi loop
         pragma Loop_Variant (Decreases => Hi - Lo);
         declare
            Mid : constant Range_Index := Lo + (Hi - Lo + 1) / 2;
         begin
            if Ranges (Mid).First <= C then
               Lo := Mid;
            else
               Hi := Mid - 1;
            end if;
         end;
      end loop;
      return (if C <= Ranges (Lo).Last then Ranges (Lo).Width else 1);
   end Of_Code;

end Fenestra.Width;
