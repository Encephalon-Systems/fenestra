--  The cell grid a frame is drawn into, and the escape sequences that turn
--  one frame into the next (only changed cells are written).
with Fenestra.Geometry; use Fenestra.Geometry;
with Fenestra.Texts;

package Fenestra.Buffers is

   Max_Symbol : constant := 16;   --  a character and its combining marks

   type Cell is record
      Symbol : String (1 .. Max_Symbol) := [1 => ' ', others => ' '];
      Len    : Natural range 0 .. Max_Symbol := 1;   --  0: covered by the wide character to its left
      Style  : Fenestra.Style := Plain;
   end record;

   Blank : constant Cell := (others => <>);

   --  Rows by columns, from 1 (Coord 0 is index 1).
   type Cell_Grid is array (Positive range <>, Positive range <>) of Cell;

   type Buffer (Width, Height : Coord) is record
      Cells : Cell_Grid (1 .. Height, 1 .. Width) := [others => [others => Blank]];
   end record;

   function Area (B : Buffer) return Rect is ((0, 0, B.Width, B.Height));

   function Get (B : Buffer; X, Y : Coord) return Cell
   with Pre => X < B.Width and then Y < B.Height;

   --  Write S at (X, Y) in Style, at most Max_Width cells, clipped to the
   --  buffer. A wide character that would not fit whole is not written.
   --  Zero-width characters join the cell before them. Returns the cells
   --  used.
   function Set_String
     (B : in out Buffer; X, Y : Coord; S : String; Style : Fenestra.Style; Max_Width : Natural)
      return Natural;

   procedure Set_String
     (B : in out Buffer; X, Y : Coord; S : String; Style : Fenestra.Style; Max_Width : Natural);

   --  A line's spans, each in its own style patched over Base.
   function Set_Line
     (B : in out Buffer; X, Y : Coord; L : Fenestra.Texts.Line; Base : Fenestra.Style;
      Max_Width : Natural) return Natural;

   --  Patch Style over every cell of R.
   procedure Set_Style (B : in out Buffer; R : Rect; Style : Fenestra.Style);

   --  Every cell of R blank.
   procedure Reset (B : in out Buffer; R : Rect);

   --  The rows as text (for tests): symbols in order, wide characters once.
   function Row (B : Buffer; Y : Coord) return String;

   --  The bytes that change a terminal showing Old into one showing New:
   --  cursor moves, SGR styles and symbols for the cells that differ.
   function Diff (Old, New_B : Buffer) return String
   with Pre => Old.Width = New_B.Width and then Old.Height = New_B.Height;

   --  SGR for a style, from a reset.
   function SGR (S : Fenestra.Style) return String;

end Fenestra.Buffers;
