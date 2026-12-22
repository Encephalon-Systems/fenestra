package body Fenestra.Layout is

   function Split (Area : Rect; Dir : Direction; Parts : Constraint_Array) return Rect_Array is
      Total : constant Natural := (if Dir = Vertical then Area.Height else Area.Width);
      Size  : array (Parts'Range) of Natural := [others => 0];
      Used  : Natural := 0;
      Result : Rect_Array (Parts'Range);
   begin
      for I in Parts'Range loop
         Size (I) :=
           (case Parts (I).Kind is
               when Length     => Parts (I).Value,
               when Percentage => Total * Parts (I).Value / 100,
               when Min        => Parts (I).Value,
               when Fill       => 0);
         Size (I) := Natural'Min (Size (I), Total);
         Used := Used + Size (I);
      end loop;

      --  Too much: cut from the end.
      for I in reverse Parts'Range loop
         exit when Used <= Total;
         declare
            Cut : constant Natural := Natural'Min (Size (I), Used - Total);
         begin
            Size (I) := Size (I) - Cut;
            Used := Used - Cut;
         end;
      end loop;

      --  What remains, to the Fill pieces by weight, else to the Min pieces.
      declare
         Spare   : constant Natural := Total - Used;
         Weights : Natural := 0;
         Kind    : Constraint_Kind := Fill;
         Last    : Natural := 0;
         Given   : Natural := 0;
      begin
         for P of Parts loop
            if P.Kind = Fill then
               Weights := Weights + P.Value;
            end if;
         end loop;
         if Weights = 0 then
            Kind := Min;
            for P of Parts loop
               if P.Kind = Min then
                  Weights := Weights + 1;
               end if;
            end loop;
         end if;
         if Weights > 0 and then Spare > 0 then
            for I in Parts'Range loop
               if Parts (I).Kind = Kind then
                  declare
                     Share : constant Natural :=
                       Spare * (if Kind = Fill then Parts (I).Value else 1) / Weights;
                  begin
                     Size (I) := Size (I) + Share;
                     Given := Given + Share;
                     Last := I;
                  end;
               end if;
            end loop;
            Size (Last) := Size (Last) + (Spare - Given);
         end if;
      end;

      declare
         Offset : Natural := 0;
      begin
         for I in Parts'Range loop
            Result (I) :=
              (if Dir = Vertical
               then (Area.X, Area.Y + Offset, Area.Width, Size (I))
               else (Area.X + Offset, Area.Y, Size (I), Area.Height));
            Offset := Offset + Size (I);
         end loop;
      end;
      return Result;
   end Split;

end Fenestra.Layout;
