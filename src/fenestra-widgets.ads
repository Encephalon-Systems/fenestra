--  Widgets, as ratatui::widgets: each renders itself into an area of a
--  Buffer, clipped to it, and keeps no state between frames (a List's
--  selection and a Text_Input's contents are the caller's).
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Fenestra.Buffers;  use Fenestra.Buffers;
with Fenestra.Geometry; use Fenestra.Geometry;
with Fenestra.Texts;     use Fenestra.Texts;

package Fenestra.Widgets is

   ----------------------------------------------------------------- Block

   type Border_Type is (Plain_Border, Rounded, Double, Thick);

   type Borders is record
      Top, Bottom, Left, Right : Boolean := False;
   end record;

   All_Borders : constant Borders := (others => True);
   No_Borders  : constant Borders := (others => False);

   type Block is record
      Sides        : Borders := All_Borders;
      Kind         : Border_Type := Plain_Border;
      Title        : Unbounded_String;
      Title_Align  : Alignment := Left;
      Border_Style : Fenestra.Style := Plain;
      Style        : Fenestra.Style := Plain;   --  the whole area
   end record;

   function Titled (Title : String; Kind : Border_Type := Plain_Border) return Block is
     ((Sides => All_Borders, Kind => Kind, Title => To_Unbounded_String (Title), others => <>));

   --  The area inside the borders.
   function Inner (B : Block; Area : Rect) return Rect
   with Pre => Valid (Area);

   procedure Render (B : Block; Area : Rect; Buf : in out Buffer);

   ------------------------------------------------------------- Paragraph

   type Paragraph is record
      Content    : Text;
      Wrap_Lines : Boolean := True;
      Scroll     : Natural := 0;   --  lines skipped from the top
      Style      : Fenestra.Style := Plain;
      Has_Block  : Boolean := False;
      Frame      : Block;
   end record;

   --  Lines it takes at Width (after wrapping), for scrolling to the end.
   function Line_Count (P : Paragraph; Width : Positive) return Natural;

   procedure Render (P : Paragraph; Area : Rect; Buf : in out Buffer);

   ----------------------------------------------------------------- Clear

   --  Blank an area (for a popup over other widgets).
   procedure Clear (Area : Rect; Buf : in out Buffer);

   ------------------------------------------------------------------ List

   type List is record
      Items           : Text;
      Selected        : Natural := 0;   --  1-based; 0 for none
      Highlight_Style : Fenestra.Style := (Reversed => True, others => <>);
      Symbol          : Unbounded_String := To_Unbounded_String ("> ");
      Has_Block       : Boolean := False;
      Frame           : Block;
   end record;

   --  Scrolled so the selected item is visible.
   procedure Render (L : List; Area : Rect; Buf : in out Buffer);

   ------------------------------------------------------------ Text_Input

   --  A one-line editor's state: UTF-8 text and a cursor counted in
   --  characters. Edits are by character, never splitting one.
   type Text_Input is record
      Value  : Unbounded_String;
      Cursor : Natural := 0;   --  characters before the cursor
   end record;

   procedure Insert (T : in out Text_Input; S : String);
   procedure Backspace (T : in out Text_Input);
   procedure Delete (T : in out Text_Input);
   procedure Move_Left (T : in out Text_Input);
   procedure Move_Right (T : in out Text_Input);
   procedure Home (T : in out Text_Input);
   procedure End_Of_Line (T : in out Text_Input);
   function Take (T : in out Text_Input) return String;   --  the value, then empty

   --  Draw it in one row of Area, scrolled so the cursor shows; Cursor_X
   --  is where the terminal cursor belongs.
   procedure Render
     (T : Text_Input; Area : Rect; Buf : in out Buffer; Style : Fenestra.Style;
      Cursor_X : out Coord);

end Fenestra.Widgets;
