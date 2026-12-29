--  UTF-8 in Ada Strings (bytes in Characters). Malformed input decodes to
--  U+FFFD one byte at a time, so any byte string can be shown.
with Fenestra.Width_Table; use Fenestra.Width_Table;

package Fenestra.UTF8 with SPARK_Mode, Pure is

   Replacement : constant Code_Point := 16#FFFD#;

   --  The code point starting at S (I), and the index after it.
   --  The character at S (I), and where the next one starts: a malformed or
   --  cut-short sequence is Replacement, one byte long.
   procedure Decode (S : String; I : Positive; C : out Code_Point; Next : out Positive)
   with Pre  => I in S'Range and then S'Last < Integer'Last,
        Post => Next - I in 1 .. 4 and then Next <= S'Last + 1
                and then (if C = Replacement then Next = I + 1 or else Next = I + 3);

   function Encode (C : Code_Point) return String;

   --  Display width of a whole string, in cells.
   function Width (S : String) return Natural
   with Pre => S'Last < Integer'Last;

end Fenestra.UTF8;
