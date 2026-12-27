with Ada.Strings.Fixed;
with System.Storage_Elements; use System.Storage_Elements;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Fenestra.UTF8;
with Fenestra.Width;
with Fenestra.Width_Table; use Fenestra.Width_Table;

package body Fenestra.Buffers is

   ESC : constant Character := Character'Val (27);

   function Get (B : Buffer; X, Y : Coord) return Cell is (B.Cells (Y + 1, X + 1));

   function Set_String
     (B : in out Buffer; X, Y : Coord; S : String; Style : Fenestra.Style; Max_Width : Natural)
      return Natural
   is
      Col  : Natural := X;
      Last : Natural := Natural'Min (B.Width, X + Natural'Min (Max_Width, B.Width));
      I    : Positive := S'First;
      Next : Positive;
      C    : Code_Point;
      Prev : Integer := -1;   --  the column last written, for combining marks
   begin
      if Y >= B.Height or else X >= B.Width then
         return 0;
      end if;
      Last := Natural'Min (Last, X + Max_Width);
      while I <= S'Last loop
         --  Printable ASCII, most text, is one cell of one byte: no decoding,
         --  encoding or width lookup (the table gives 1 for all of it).
         if S (I) in ' ' .. '~' then
            exit when Col + 1 > Last;
            B.Cells (Y + 1, Col + 1) := (Symbol => [1 => S (I), others => ' '], Len => 1, Style => Style);
            Prev := Col;
            Col := Col + 1;
            I := I + 1;
            goto Next_Character;
         end if;
         UTF8.Decode (S, I, C, Next);
         declare
            E : constant String := UTF8.Encode (C);
            W : constant Natural := Natural (Width.Of_Code (C));
         begin
            if W = 0 then
               if Prev >= 0 and then C >= 32 then
                  declare
                     P : Cell renames B.Cells (Y + 1, Prev + 1);
                  begin
                     if P.Len + E'Length <= Max_Symbol then
                        P.Symbol (P.Len + 1 .. P.Len + E'Length) := E;
                        P.Len := P.Len + E'Length;
                     end if;
                  end;
               end if;
            else
               exit when Col + W > Last;
               B.Cells (Y + 1, Col + 1) := (Symbol => [others => ' '], Len => E'Length, Style => Style);
               B.Cells (Y + 1, Col + 1).Symbol (1 .. E'Length) := E;
               for K in 1 .. W - 1 loop
                  B.Cells (Y + 1, Col + 1 + K) := (Symbol => [others => ' '], Len => 0, Style => Style);
               end loop;
               Prev := Col;
               Col := Col + W;
            end if;
         end;
         I := Next;
         <<Next_Character>>
      end loop;
      return Col - X;
   end Set_String;

   procedure Set_String
     (B : in out Buffer; X, Y : Coord; S : String; Style : Fenestra.Style; Max_Width : Natural)
   is
      Used : constant Natural := Set_String (B, X, Y, S, Style, Max_Width);
   begin
      pragma Unreferenced (Used);
   end Set_String;

   function Set_Line
     (B : in out Buffer; X, Y : Coord; L : Fenestra.Texts.Line; Base : Fenestra.Style;
      Max_Width : Natural) return Natural
   is
      Used : Natural := 0;
   begin
      for Sp of L.Spans loop
         exit when Used >= Max_Width or else X + Used >= B.Width;
         Used := Used + Set_String
           (B, X + Used, Y, To_String (Sp.Content), Patch (Base, Sp.Style), Max_Width - Used);
      end loop;
      return Used;
   end Set_Line;

   procedure Set_Style (B : in out Buffer; R : Rect; Style : Fenestra.Style) is
      Clip : constant Rect := Intersection (R, Area (B));
   begin
      for Y in Clip.Y .. Clip.Y + Clip.Height - 1 loop
         for X in Clip.X .. Clip.X + Clip.Width - 1 loop
            B.Cells (Y + 1, X + 1).Style := Patch (B.Cells (Y + 1, X + 1).Style, Style);
         end loop;
      end loop;
   end Set_Style;

   procedure Reset (B : in out Buffer; R : Rect) is
      Clip : constant Rect := Intersection (R, Area (B));
   begin
      for Y in Clip.Y .. Clip.Y + Clip.Height - 1 loop
         for X in Clip.X .. Clip.X + Clip.Width - 1 loop
            B.Cells (Y + 1, X + 1) := Blank;
         end loop;
      end loop;
   end Reset;

   function Row (B : Buffer; Y : Coord) return String is
      R : Unbounded_String;
   begin
      for X in 0 .. B.Width - 1 loop
         declare
            C : constant Cell := Get (B, X, Y);
         begin
            Append (R, C.Symbol (1 .. C.Len));
         end;
      end loop;
      return To_String (R);
   end Row;

   function Img (N : Natural) return String is
     (Ada.Strings.Fixed.Trim (Natural'Image (N), Ada.Strings.Left));

   function Color_Code (C : Color; Ground : Natural) return String is
     (case C.Kind is
         when Reset   => "",
         when Indexed => ";" & Img (Ground) & ";5;" & Img (Natural (C.Index)),
         when RGB     => ";" & Img (Ground) & ";2;" & Img (Natural (C.R)) & ";"
                         & Img (Natural (C.G)) & ";" & Img (Natural (C.B)));

   function SGR (S : Fenestra.Style) return String is
     (ESC & "[0"
      & (if S.Bold then ";1" else "") & (if S.Dim then ";2" else "")
      & (if S.Italic then ";3" else "") & (if S.Underline then ";4" else "")
      & (if S.Reversed then ";7" else "")
      & Color_Code (S.Fg, 38) & Color_Code (S.Bg, 48) & "m");

   function Diff (Old, New_B : Buffer) return String is
      Out_S     : Unbounded_String;
      Cursor_X  : Integer := -1;
      Cursor_Y  : Integer := -1;
      Have_Style : Boolean := False;
      Current   : Fenestra.Style;
   begin
      for Y in 0 .. New_B.Height - 1 loop
         --  A row whose bytes are the same in both frames is the same row
         --  (every part of a cell is discrete): one comparison of memory.
         --  Rows that differ, even only in padding, are compared cell by cell.
         if New_B.Width > 0 then
            declare
               Size : constant Storage_Offset :=
                 Storage_Offset (New_B.Width) * Storage_Offset (Cell'Object_Size / System.Storage_Unit);
               N_Row : Storage_Array (1 .. Size) with Import, Address => New_B.Cells (Y + 1, 1)'Address;
               O_Row : Storage_Array (1 .. Size) with Import, Address => Old.Cells (Y + 1, 1)'Address;
            begin
               if N_Row = O_Row then
                  goto Next_Row;
               end if;
            end;
         end if;
         for X in 0 .. New_B.Width - 1 loop
            declare
               --  Renamed, not copied: most cells are unchanged.
               N : Cell renames New_B.Cells (Y + 1, X + 1);
               O : Cell renames Old.Cells (Y + 1, X + 1);
            begin
               if N /= O and then N.Len > 0 then
                  if X /= Cursor_X or else Y /= Cursor_Y then
                     Append (Out_S, ESC & "[" & Img (Y + 1) & ";" & Img (X + 1) & "H");
                  end if;
                  if not Have_Style or else N.Style /= Current then
                     Append (Out_S, SGR (N.Style));
                     Current := N.Style;
                     Have_Style := True;
                  end if;
                  Append (Out_S, N.Symbol (1 .. N.Len));
                  Cursor_Y := Y;
                  --  A wide character moves the cursor over the cells it covers.
                  Cursor_X := X + 1;
                  while Cursor_X < New_B.Width and then New_B.Cells (Y + 1, Cursor_X + 1).Len = 0 loop
                     Cursor_X := Cursor_X + 1;
                  end loop;
               end if;
            end;
         end loop;
         <<Next_Row>>
      end loop;
      if Have_Style then
         Append (Out_S, SGR (Plain));
      end if;
      return To_String (Out_S);
   end Diff;

end Fenestra.Buffers;
