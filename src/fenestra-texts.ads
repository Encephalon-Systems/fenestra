--  Styled text, as ratatui::text: a Span is a run of one style, a Line a
--  row of spans with an alignment, a Text a list of lines.
with Ada.Containers.Indefinite_Vectors;
with Ada.Containers.Vectors;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

package Fenestra.Texts is

   type Span is record
      Content : Unbounded_String;
      Style   : Fenestra.Style := Plain;
   end record;

   function Raw (S : String; St : Fenestra.Style := Plain) return Span is
     ((To_Unbounded_String (S), St));

   package Span_Vectors is new Ada.Containers.Vectors (Positive, Span);

   type Line is record
      Spans : Span_Vectors.Vector;
      Align : Alignment := Left;
   end record;

   function To_Line (S : String; St : Fenestra.Style := Plain; Align : Alignment := Left) return Line;
   function To_Line (Sp : Span; Align : Alignment := Left) return Line;

   procedure Append (L : in out Line; Sp : Span);

   --  Display width, in cells.
   function Width (L : Line) return Natural;

   package Line_Vectors is new Ada.Containers.Vectors (Positive, Line);
   subtype Text is Line_Vectors.Vector;

   --  One line per newline-separated piece of S.
   function To_Text (S : String; St : Fenestra.Style := Plain) return Text;

   --  Lines no wider than Width cells, breaking at spaces where it can and
   --  inside a word only when the word alone is too wide (ratatui's
   --  Wrap { trim: true }). Each wrapped line keeps the source's alignment.
   function Wrap (T : Text; Width : Positive) return Text;

   package String_Vectors is new Ada.Containers.Indefinite_Vectors (Positive, String);

end Fenestra.Texts;
