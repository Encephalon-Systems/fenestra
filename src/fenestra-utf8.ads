--  UTF-8 in Ada Strings (bytes in Characters). Malformed input decodes to
--  U+FFFD one byte at a time, so any byte string can be shown.
with Fenestra.Width_Table; use Fenestra.Width_Table;

package Fenestra.UTF8 with Pure is

   Replacement : constant Code_Point := 16#FFFD#;

   --  The code point starting at S (I), and the index after it.
   procedure Decode (S : String; I : Positive; C : out Code_Point; Next : out Positive)
   with Pre => I in S'Range;

   function Encode (C : Code_Point) return String;

   --  Display width of a whole string, in cells.
   function Width (S : String) return Natural;

end Fenestra.UTF8;
