with Fenestra.UTF8;
with Fenestra.Width_Table; use Fenestra.Width_Table;

package body Fenestra.Widgets is

   ----------------------------------------------------------------- Block

   type Glyphs is record
      H, V, TL, TR, BL, BR : String (1 .. 3);
   end record;

   function Glyphs_Of (K : Border_Type) return Glyphs is
     (case K is
         when Plain_Border => ("─", "│", "┌", "┐", "└", "┘"),
         when Rounded      => ("─", "│", "╭", "╮", "╰", "╯"),
         when Double       => ("═", "║", "╔", "╗", "╚", "╝"),
         when Thick        => ("━", "┃", "┏", "┓", "┗", "┛"));

   function Inner (B : Block; Area : Rect) return Rect is
      R : Rect := Area;
   begin
      if B.Sides.Left then
         R := Drop_Left (R, 1);
      end if;
      if B.Sides.Right then
         R := Take_Left (R, (if R.Width > 0 then R.Width - 1 else 0));
      end if;
      if B.Sides.Top or else Length (B.Title) > 0 then
         R := Drop_Top (R, 1);
      end if;
      if B.Sides.Bottom then
         R := Take_Top (R, (if R.Height > 0 then R.Height - 1 else 0));
      end if;
      return R;
   end Inner;

   procedure Render (B : Block; Area : Rect; Buf : in out Buffer) is
      A : constant Rect := Intersection (Area, Buffers.Area (Buf));
      G : constant Glyphs := Glyphs_Of (B.Kind);
      S : constant Fenestra.Style := Patch (B.Style, B.Border_Style);
   begin
      if Is_Empty (A) then
         return;
      end if;
      Set_Style (Buf, A, B.Style);
      if B.Sides.Top then
         for X in A.X .. A.X + A.Width - 1 loop
            Set_String (Buf, X, A.Y, G.H, S, 1);
         end loop;
      end if;
      if B.Sides.Bottom then
         for X in A.X .. A.X + A.Width - 1 loop
            Set_String (Buf, X, A.Y + A.Height - 1, G.H, S, 1);
         end loop;
      end if;
      if B.Sides.Left then
         for Y in A.Y .. A.Y + A.Height - 1 loop
            Set_String (Buf, A.X, Y, G.V, S, 1);
         end loop;
      end if;
      if B.Sides.Right then
         for Y in A.Y .. A.Y + A.Height - 1 loop
            Set_String (Buf, A.X + A.Width - 1, Y, G.V, S, 1);
         end loop;
      end if;
      if B.Sides.Top and then B.Sides.Left then
         Set_String (Buf, A.X, A.Y, G.TL, S, 1);
      end if;
      if B.Sides.Top and then B.Sides.Right then
         Set_String (Buf, A.X + A.Width - 1, A.Y, G.TR, S, 1);
      end if;
      if B.Sides.Bottom and then B.Sides.Left then
         Set_String (Buf, A.X, A.Y + A.Height - 1, G.BL, S, 1);
      end if;
      if B.Sides.Bottom and then B.Sides.Right then
         Set_String (Buf, A.X + A.Width - 1, A.Y + A.Height - 1, G.BR, S, 1);
      end if;
      if Length (B.Title) > 0 then
         declare
            Left_Edge  : constant Natural := A.X + (if B.Sides.Left then 1 else 0);
            Right_Edge : constant Natural := A.X + A.Width - (if B.Sides.Right then 1 else 0);
            Room       : constant Natural := (if Right_Edge > Left_Edge then Right_Edge - Left_Edge else 0);
            T          : constant String := To_String (B.Title);
            W          : constant Natural := Natural'Min (UTF8.Width (T), Room);
            X          : constant Natural :=
              (case B.Title_Align is
                  when Left   => Left_Edge,
                  when Center => Left_Edge + (Room - W) / 2,
                  when Right  => Right_Edge - W);
         begin
            Set_String (Buf, X, A.Y, T, Patch (S, B.Style), Room);
         end;
      end if;
   end Render;

   ------------------------------------------------------------- Paragraph

   function Lines_For (P : Paragraph; Width : Positive) return Text is
     (if P.Wrap_Lines then Wrap (P.Content, Width) else P.Content);

   function Line_Count (P : Paragraph; Width : Positive) return Natural is
     (Natural (Lines_For (P, Width).Length));

   procedure Render (P : Paragraph; Area : Rect; Buf : in out Buffer) is
      A : constant Rect := Intersection (Area, Buffers.Area (Buf));
      R : Rect := A;
   begin
      if Is_Empty (A) then
         return;
      end if;
      Set_Style (Buf, A, P.Style);
      if P.Has_Block then
         Render (P.Frame, A, Buf);
         R := Inner (P.Frame, A);
      end if;
      if Is_Empty (R) then
         return;
      end if;
      declare
         Lines : constant Text := Lines_For (P, R.Width);
         Row   : Natural := 0;
      begin
         for I in Lines.First_Index + P.Scroll .. Lines.Last_Index loop
            exit when Row >= R.Height;
            declare
               L    : constant Line := Lines (I);
               W    : constant Natural := Natural'Min (Width (L), R.Width);
               X    : constant Natural :=
                 (case L.Align is
                     when Left   => R.X,
                     when Center => R.X + (R.Width - W) / 2,
                     when Right  => R.X + R.Width - W);
               Used : constant Natural := Set_Line (Buf, X, R.Y + Row, L, P.Style, R.Width - (X - R.X));
            begin
               pragma Unreferenced (Used);
            end;
            Row := Row + 1;
         end loop;
      end;
   end Render;

   procedure Clear (Area : Rect; Buf : in out Buffer) is
   begin
      Reset (Buf, Area);
   end Clear;

   ------------------------------------------------------------------ List

   procedure Render (L : List; Area : Rect; Buf : in out Buffer) is
      A : constant Rect := Intersection (Area, Buffers.Area (Buf));
      R : Rect := A;
   begin
      if Is_Empty (A) then
         return;
      end if;
      if L.Has_Block then
         Render (L.Frame, A, Buf);
         R := Inner (L.Frame, A);
      end if;
      if Is_Empty (R) then
         return;
      end if;
      declare
         Sym    : constant String := To_String (L.Symbol);
         Sym_W  : constant Natural := Natural'Min (UTF8.Width (Sym), R.Width);
         Offset : constant Natural :=
           (if L.Selected > R.Height then L.Selected - R.Height else 0);
         Row    : Natural := 0;
      begin
         for I in L.Items.First_Index + Offset .. L.Items.Last_Index loop
            exit when Row >= R.Height;
            declare
               Y    : constant Coord := R.Y + Row;
               Sel  : constant Boolean := I = L.Selected;
               Used : Natural;
            begin
               if Sel then
                  Set_String (Buf, R.X, Y, Sym, Plain, Sym_W);
               end if;
               Used := Set_Line (Buf, R.X + Sym_W, Y, L.Items (I), Plain, R.Width - Sym_W);
               pragma Unreferenced (Used);
               if Sel then
                  Set_Style (Buf, (R.X, Y, R.Width, 1), L.Highlight_Style);
               end if;
            end;
            Row := Row + 1;
         end loop;
      end;
   end Render;

   ------------------------------------------------------------ Text_Input

   --  Byte index in S where character N (from 0) starts; S'Last + 1 past the end.
   function Byte_At (S : String; N : Natural) return Positive is
      I    : Positive := S'First;
      Next : Positive;
      C    : Code_Point;
   begin
      for K in 1 .. N loop
         exit when I > S'Last;
         UTF8.Decode (S, I, C, Next);
         I := Next;
      end loop;
      return I;
   end Byte_At;

   function Chars (S : String) return Natural is
      I    : Positive := S'First;
      Next : Positive;
      C    : Code_Point;
      N    : Natural := 0;
   begin
      while I <= S'Last loop
         UTF8.Decode (S, I, C, Next);
         I := Next;
         N := N + 1;
      end loop;
      return N;
   end Chars;

   procedure Insert (T : in out Text_Input; S : String) is
      V : constant String := To_String (T.Value);
      B : constant Positive := Byte_At (V, T.Cursor);
   begin
      T.Value := To_Unbounded_String (V (V'First .. B - 1) & S & V (B .. V'Last));
      T.Cursor := T.Cursor + Chars (S);
   end Insert;

   procedure Backspace (T : in out Text_Input) is
   begin
      if T.Cursor > 0 then
         T.Cursor := T.Cursor - 1;
         Delete (T);
      end if;
   end Backspace;

   procedure Delete (T : in out Text_Input) is
      V : constant String := To_String (T.Value);
      B : constant Positive := Byte_At (V, T.Cursor);
      E : constant Positive := Byte_At (V, T.Cursor + 1);
   begin
      T.Value := To_Unbounded_String (V (V'First .. B - 1) & V (E .. V'Last));
   end Delete;

   procedure Move_Left (T : in out Text_Input) is
   begin
      if T.Cursor > 0 then
         T.Cursor := T.Cursor - 1;
      end if;
   end Move_Left;

   procedure Move_Right (T : in out Text_Input) is
   begin
      T.Cursor := Natural'Min (T.Cursor + 1, Chars (To_String (T.Value)));
   end Move_Right;

   procedure Home (T : in out Text_Input) is
   begin
      T.Cursor := 0;
   end Home;

   procedure End_Of_Line (T : in out Text_Input) is
   begin
      T.Cursor := Chars (To_String (T.Value));
   end End_Of_Line;

   function Take (T : in out Text_Input) return String is
      V : constant String := To_String (T.Value);
   begin
      T := (others => <>);
      return V;
   end Take;

   procedure Render
     (T : Text_Input; Area : Rect; Buf : in out Buffer; Style : Fenestra.Style;
      Cursor_X : out Coord)
   is
      V     : constant String := To_String (T.Value);
      Cut   : constant Positive := Byte_At (V, T.Cursor);
      Start : Positive := V'First;
      Next  : Positive;
      C     : Code_Point;
   begin
      Cursor_X := Area.X;
      if Area.Width = 0 or else Area.Height = 0 then
         return;
      end if;
      --  Drop characters from the left until the cursor fits (it needs a cell).
      while UTF8.Width (V (Start .. Cut - 1)) > Area.Width - 1 loop
         UTF8.Decode (V, Start, C, Next);
         Start := Next;
      end loop;
      Set_Style (Buf, (Area.X, Area.Y, Area.Width, 1), Style);
      Set_String (Buf, Area.X, Area.Y, V (Start .. V'Last), Style, Area.Width);
      Cursor_X := Area.X + UTF8.Width (V (Start .. Cut - 1));
   end Render;

end Fenestra.Widgets;
