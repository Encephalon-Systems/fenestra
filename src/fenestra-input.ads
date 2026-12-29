--  Terminal input bytes to key events. Pure: the Terminal feeds it what it
--  reads, so it is tested without a terminal.
--
--  Recognised: UTF-8 characters; Enter, Tab, Backspace (DEL and ^H), Esc;
--  Ctrl+letter; Alt+character (ESC prefix); arrows, Home, End, Insert,
--  Delete, Page Up/Down and F1-F12 in the xterm and VT forms (CSI and SS3),
--  with xterm's modifier parameter (1;5A is Ctrl+Up).
with Fenestra.Width_Table; use Fenestra.Width_Table;

package Fenestra.Input with SPARK_Mode is

   type Key_Code is
     (Char, Enter, Tab, Back_Tab, Backspace, Esc, Up, Down, Left, Right, Home, End_Key,
      Insert, Delete, Page_Up, Page_Down, F1, F2, F3, F4, F5, F6, F7, F8, F9, F10, F11, F12);

   type Key is record
      Code  : Key_Code := Char;
      Ch    : Code_Point := 0;   --  for Char
      Ctrl  : Boolean := False;
      Alt   : Boolean := False;
      Shift : Boolean := False;
   end record;

   type Parse_Result is (Parsed, Incomplete, Unknown);

   --  The key at the start of S. Parsed: Used bytes make Key. Incomplete:
   --  S is the start of a longer sequence (read more, or after a pause
   --  treat a lone ESC as Esc). Unknown: skip Used bytes.
   procedure Parse (S : String; K : out Key; Used : out Natural; Result : out Parse_Result)
   with Pre  => S'Length > 0 and then S'Last < Integer'Last,
        Post => Used <= S'Length and then (if Result /= Incomplete then Used >= 1),
        Subprogram_Variant => (Decreases => S'Length);   --  Alt + a key reads the key once

end Fenestra.Input;
