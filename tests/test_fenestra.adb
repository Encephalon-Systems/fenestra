--  Fenestra's tests, headless: widgets render into a Buffer and the rows
--  are compared as text; Diff and Input are compared byte for byte.
with Ada.Command_Line;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO;           use Ada.Text_IO;
with Fenestra;              use Fenestra;
with Fenestra.Buffers;      use Fenestra.Buffers;
with Fenestra.Geometry;     use Fenestra.Geometry;
with Fenestra.Input;        use Fenestra.Input;
with Fenestra.Layout;       use Fenestra.Layout;
with Fenestra.Texts;         use Fenestra.Texts;
with Fenestra.UTF8;
with Fenestra.Width;
with Fenestra.Width_Table;  use Fenestra.Width_Table;
with Fenestra.Widgets;      use Fenestra.Widgets;

procedure Test_Fenestra is

   Failures : Natural := 0;
   ESC      : constant Character := Character'Val (27);

   procedure Expect (Ok : Boolean; What : String) is
   begin
      if Ok then
         Put_Line ("ok   " & What);
      else
         Put_Line ("FAIL " & What);
         Failures := Failures + 1;
      end if;
   end Expect;

   procedure Expect_Eq (Got, Want, What : String) is
   begin
      Expect (Got = Want, What);
      if Got /= Want then
         Put_Line ("     got  [" & Got & "]");
         Put_Line ("     want [" & Want & "]");
      end if;
   end Expect_Eq;

   function U (C : Natural) return String is (UTF8.Encode (Code_Point (C)));

   ---------------------------------------------------------------- width

   procedure Test_Width is
      Bad : Natural := 0;
   begin
      Expect (Fenestra.Width.Of_Code (Character'Pos ('a')) = 1, "width of 'a' is 1");
      Expect (Fenestra.Width.Of_Code (16#4E2D#) = 2, "width of a CJK ideograph is 2");
      Expect (Fenestra.Width.Of_Code (16#0301#) = 0, "width of a combining acute is 0");
      Expect (Fenestra.Width.Of_Code (16#1F600#) = 2, "width of an emoji is 2");
      Expect (Fenestra.Width.Of_Code (16#1F#) = 0, "width of a control character is 0");
      --  The binary search against a plain scan of the table, everywhere.
      for C in Code_Point loop
         declare
            Scan : Cell_Width := 1;
         begin
            for R of Ranges loop
               if C in R.First .. R.Last then
                  Scan := R.Width;
               end if;
               exit when R.First > C;
            end loop;
            if Fenestra.Width.Of_Code (C) /= Scan then
               Bad := Bad + 1;
            end if;
         end;
      end loop;
      Expect (Bad = 0, "binary search agrees with a scan for all 1,114,112 code points");
   end Test_Width;

   ----------------------------------------------------------------- utf8

   type Malformed is array (1 .. 4) of Unbounded_String;

   procedure Test_UTF8 is
      Bad  : Natural := 0;
      C    : Code_Point;
      Next : Positive;
   begin
      for V in Code_Point loop
         if V not in 16#D800# .. 16#DFFF# then
            declare
               S : constant String := UTF8.Encode (V);
            begin
               UTF8.Decode (S, S'First, C, Next);
               if C /= V or else Next /= S'Last + 1 then
                  Bad := Bad + 1;
               end if;
            end;
         end if;
      end loop;
      Expect (Bad = 0, "UTF-8 encode/decode round trip for every scalar value");
      for Bytes of Malformed'(To_Unbounded_String (Character'Val (16#C0#) & Character'Val (16#80#)),  --  overlong
                              To_Unbounded_String (Character'Val (16#ED#) & Character'Val (16#A0#)
                                                   & Character'Val (16#80#)),                    --  surrogate
                              To_Unbounded_String (Character'Val (16#E2#) & "xx"),              --  bad continuation
                              To_Unbounded_String ([1 => Character'Val (16#FF#)])) loop
         UTF8.Decode (To_String (Bytes), 1, C, Next);
         if C /= UTF8.Replacement or else Next /= 2 then
            Bad := Bad + 1;
         end if;
      end loop;
      Expect (Bad = 0, "malformed UTF-8 decodes to U+FFFD one byte at a time");
      Expect (UTF8.Width ("日本語 ok") = 9, "width of '日本語 ok' is 9");
   end Test_UTF8;

   ------------------------------------------------------------- geometry

   procedure Test_Geometry is
      A : constant Rect := (2, 3, 10, 5);
   begin
      Expect (Intersection (A, (8, 6, 10, 10)) = (8, 6, 4, 2), "intersection of overlapping rects");
      Expect (Is_Empty (Intersection (A, (20, 20, 3, 3))), "intersection of apart rects is empty");
      Expect (Inner (A, 1) = (3, 4, 8, 3), "inner by a margin of 1");
      Expect (Is_Empty (Inner (A, 3)), "a margin too large leaves nothing");
   end Test_Geometry;

   --------------------------------------------------------------- layout

   procedure Test_Layout is
      Area : constant Rect := (0, 0, 40, 10);
      R    : constant Rect_Array := Split (Area, Vertical, [Length (1), Fill, Length (3), Length (1)]);
      H    : constant Rect_Array := Split (Area, Horizontal, [Percentage (25), Fill (1), Fill (3)]);
      Over : constant Rect_Array := Split (Area, Vertical, [Length (6), Length (6), Min (2)]);
      Mins : constant Rect_Array := Split (Area, Vertical, [Length (2), Min (1), Min (1)]);
   begin
      Expect (R (1).Height = 1 and then R (2) = (0, 1, 40, 5) and then R (3).Height = 3
              and then R (4) = (0, 9, 40, 1),
              "vertical split: Length 1, Fill, Length 3, Length 1 in 10 rows");
      Expect (H (1).Width = 10 and then H (2).Width = 7 and then H (3).Width = 23
              and then H (3).X = 17,
              "horizontal split: 25%, Fill 1, Fill 3 in 40 columns");
      Expect (Over (1).Height = 6 and then Over (2).Height = 4 and then Over (3).Height = 0,
              "too much: cut from the end");
      Expect (Mins (2).Height = 4 and then Mins (3).Height = 4, "no Fill: spare shared among Min");
   end Test_Layout;

   ----------------------------------------------------------------- wrap

   function Lines_Of (T : Text) return String is
      S : Unbounded_String;
   begin
      for L of T loop
         for Sp of L.Spans loop
            Append (S, Sp.Content);
         end loop;
         Append (S, "|");
      end loop;
      return To_String (S);
   end Lines_Of;

   procedure Test_Wrap is
   begin
      Expect_Eq (Lines_Of (Wrap (To_Text ("the quick brown fox"), 10)), "the quick|brown fox|",
                 "wrap at spaces");
      Expect_Eq (Lines_Of (Wrap (To_Text ("abcdefghijkl"), 5)), "abcde|fghij|kl|",
                 "a word wider than the line breaks inside");
      Expect_Eq (Lines_Of (Wrap (To_Text ("日本語のテ"), 4)), "日本|語の|テ|",
                 "wide characters wrap by cells");
      Expect_Eq (Lines_Of (Wrap (To_Text ("one" & ASCII.LF & ASCII.LF & "two"), 8)), "one||two|",
                 "newlines and an empty line are kept");
      Expect_Eq (Lines_Of (Wrap (To_Text ("a  b   c"), 20)), "a  b   c|", "inner spaces are kept");
      Expect_Eq (Lines_Of (Wrap (To_Text ("ab cd ef"), 5)), "ab cd|ef|", "a line that fits exactly is not broken");
   end Test_Wrap;

   --------------------------------------------------------------- buffer

   procedure Test_Buffer is
      B : Buffer (6, 2);
      N : Natural;
   begin
      N := Set_String (B, 0, 0, "ab日本", Plain, 6);
      Expect (N = 6 and then Row (B, 0) = "ab日本", "a wide character takes two cells");
      N := Set_String (B, 0, 1, "abcde日", Plain, 6);
      Expect (N = 5 and then Row (B, 1) = "abcde ", "a wide character that does not fit is not written");
      N := Set_String (B, 0, 1, "e" & U (16#301#) & "x", Plain, 6);
      Expect_Eq (Row (B, 1), "e" & U (16#301#) & "xcde ", "a combining mark joins the cell before");
   end Test_Buffer;

   procedure Test_Diff is
      A, B : Buffer (5, 2);
   begin
      Expect_Eq (Diff (A, B), "", "no change, no output");
      Set_String (B, 2, 0, "x", (Bold => True, others => <>), 1);
      Expect_Eq (Diff (A, B), ESC & "[1;3H" & ESC & "[0;1mx" & ESC & "[0m", "one cell: move, style, symbol, reset");
      Set_String (B, 3, 0, "y", (Bold => True, others => <>), 1);
      Expect_Eq (Diff (A, B), ESC & "[1;3H" & ESC & "[0;1mxy" & ESC & "[0m", "neighbouring cells need no move");
      Set_String (B, 0, 1, "z", (Fg => Rgb (1, 2, 3), others => <>), 1);
      Expect (Diff (A, B)'Length > 0 and then Ada.Strings.Unbounded.Index
                (To_Unbounded_String (Diff (A, B)), ESC & "[0;38;2;1;2;3m") > 0,
              "an RGB foreground is 38;2;r;g;b");
   end Test_Diff;

   -------------------------------------------------------------- widgets

   procedure Test_Block is
      B : Buffer (10, 3);
   begin
      Render (Titled ("Hi", Rounded), Area (B), B);
      Expect_Eq (Row (B, 0), "╭Hi──────╮", "rounded block, top row with title");
      Expect_Eq (Row (B, 1), "│        │", "rounded block, middle row");
      Expect_Eq (Row (B, 2), "╰────────╯", "rounded block, bottom row");
      Expect (Inner (Titled ("Hi"), Area (B)) = (1, 1, 8, 1), "inner area of a bordered block");
   end Test_Block;

   procedure Test_Paragraph is
      B : Buffer (9, 3);
      P : Paragraph := (Content => To_Text ("one two three four"), others => <>);
   begin
      Render (P, Area (B), B);
      Expect_Eq (Row (B, 0) & "|" & Row (B, 1) & "|" & Row (B, 2), "one two  |three    |four     ",
                 "paragraph wraps into its area");
      Reset (B, Area (B));
      P.Scroll := 1;
      Render (P, Area (B), B);
      Expect_Eq (Row (B, 0), "three    ", "paragraph scrolls");
      Reset (B, Area (B));
      P := (Content => [To_Line ("mid", Align => Center)], others => <>);
      Render (P, Area (B), B);
      Expect_Eq (Row (B, 0), "   mid   ", "centred line");
   end Test_Paragraph;

   procedure Test_List is
      B : Buffer (8, 2);
      L : constant List :=
        (Items => [To_Line ("a"), To_Line ("b"), To_Line ("c")], Selected => 3, others => <>);
   begin
      Render (L, Area (B), B);
      Expect_Eq (Row (B, 0) & "|" & Row (B, 1), "  b     |> c     ", "list scrolls to its selection");
      Expect (Get (B, 5, 1).Style.Reversed and then not Get (B, 5, 0).Style.Reversed,
              "the selected row is highlighted to its end");
   end Test_List;

   procedure Test_Input_Field is
      T : Text_Input;
      B : Buffer (5, 1);
      X : Coord;
   begin
      Insert (T, "héllo");
      Move_Left (T);
      Move_Left (T);
      Insert (T, "日");
      Expect_Eq (To_String (T.Value), "hél日lo", "insert at the cursor, by character");
      Backspace (T);
      Backspace (T);
      Expect_Eq (To_String (T.Value), "hélo", "backspace removes whole characters");
      Home (T);
      Delete (T);
      End_Of_Line (T);
      Expect (To_String (T.Value) = "élo" and then T.Cursor = 3, "delete and end");
      Insert (T, "!!!!");
      Render (T, Area (B), B, Plain, X);
      Expect_Eq (Row (B, 0), "!!!! ", "the field scrolls to keep the cursor in view");
      Expect (X = 4, "the cursor sits in the last cell");
   end Test_Input_Field;

   ---------------------------------------------------------------- input

   procedure Check_Key (S : String; Want : Key; Want_Used : Natural; What : String) is
      K      : Key;
      Used   : Natural;
      Result : Parse_Result;
   begin
      Parse (S, K, Used, Result);
      Expect (Result = Parsed and then K = Want and then Used = Want_Used, What);
   end Check_Key;

   procedure Check_Incomplete (S : String; What : String) is
      K      : Key;
      Used   : Natural;
      Result : Parse_Result;
   begin
      Parse (S, K, Used, Result);
      Expect (Result = Incomplete, What);
   end Check_Incomplete;

   procedure Test_Keys is
   begin
      Check_Key (ESC & "[A", (Code => Up, others => <>), 3, "ESC [ A is Up");
      Check_Key (ESC & "OP", (Code => F1, others => <>), 3, "ESC O P is F1");
      Check_Key (ESC & "[1;5C", (Code => Right, Ctrl => True, others => <>), 6, "ESC [ 1;5C is Ctrl+Right");
      Check_Key (ESC & "[3~", (Code => Delete, others => <>), 4, "ESC [ 3 ~ is Delete");
      Check_Key (ESC & "[5~x", (Code => Page_Up, others => <>), 4, "Page Up, leaving what follows");
      Check_Key (ESC & "[24~", (Code => F12, others => <>), 5, "ESC [ 24 ~ is F12");
      Check_Key (ESC & "x", (Code => Char, Ch => Character'Pos ('x'), Alt => True, others => <>), 2,
                 "ESC x is Alt+x");
      Check_Key ([1 => Character'Val (3)], (Code => Char, Ch => Character'Pos ('c'), Ctrl => True, others => <>), 1,
                 "^C is Ctrl+c");
      Check_Key ([1 => Character'Val (127)], (Code => Backspace, others => <>), 1, "DEL is Backspace");
      Check_Key ([1 => Character'Val (13)], (Code => Enter, others => <>), 1, "CR is Enter");
      Check_Key (U (16#E9#) & "z", (Code => Char, Ch => 16#E9#, others => <>), 2, "UTF-8 é");
      Check_Key (U (16#1F680#), (Code => Char, Ch => 16#1F680#, others => <>), 4, "UTF-8 emoji");
      Check_Incomplete ([1 => ESC], "a lone ESC is incomplete (the terminal waits, then calls it Esc)");
      Check_Incomplete (ESC & "[1;", "a CSI without its final byte is incomplete");
      Check_Incomplete ([1 => Character'Val (16#E6#)], "a truncated UTF-8 character is incomplete");
   end Test_Keys;

begin
   Test_Width;
   Test_UTF8;
   Test_Geometry;
   Test_Layout;
   Test_Wrap;
   Test_Buffer;
   Test_Diff;
   Test_Block;
   Test_Paragraph;
   Test_List;
   Test_Input_Field;
   Test_Keys;
   New_Line;
   Put_Line (if Failures = 0 then "all passed" else Natural'Image (Failures) & " failed");
   Ada.Command_Line.Set_Exit_Status (if Failures = 0 then 0 else 1);
end Test_Fenestra;
