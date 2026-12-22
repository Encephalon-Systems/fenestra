--  A chat-shaped demo of Fenestra: a title bar, a scrolling conversation
--  in a rounded block, a one-line input box and a status line. The other
--  side only echoes, with the message's width in cells, so wide text
--  (日本語, emoji) can be checked by eye.
--
--  Keys: type and Enter to send; Left/Right/Home/End/Backspace/Delete edit;
--  Page Up/Down scroll; Esc or Ctrl+C quits.
with Fenestra;          use Fenestra;
with Fenestra.Buffers;  use Fenestra.Buffers;
with Fenestra.Geometry; use Fenestra.Geometry;
with Fenestra.Input;    use Fenestra.Input;
with Fenestra.Layout;   use Fenestra.Layout;
with Fenestra.Terminals; use Fenestra.Terminals;
with Fenestra.Texts;     use Fenestra.Texts;
with Fenestra.UTF8;
with Fenestra.Widgets;  use Fenestra.Widgets;
with Fenestra.Width_Table; use Fenestra.Width_Table;

procedure Chat_Demo is
   Accent : constant Color := Rgb (120, 170, 255);
   Muted  : constant Style := (Fg => Rgb (140, 140, 150), Italic => True, others => <>);
   You    : constant Style := (Fg => Rgb (255, 200, 120), Bold => True, others => <>);
   Them   : constant Style := (Fg => Accent, Bold => True, others => <>);

   T       : Terminal;
   Log     : Text;
   Field   : Text_Input;
   Back    : Natural := 0;   --  lines scrolled back from the end
   Quit    : Boolean := False;
   E       : Event;

   procedure Say (Who : String; Who_Style : Style; What : String) is
      L : Line := To_Line (Who & ": ", Who_Style);
   begin
      Append (L, Raw (What));
      Log.Append (L);
   end Say;

   procedure Draw_Frame is
      Frame : Buffer (Width (T), Height (T));
      Rows  : constant Rect_Array :=
        Split (Area (Frame), Vertical, [Length (1), Fill, Length (3), Length (1)]);
      Talk  : Paragraph :=
        (Content => Log, Has_Block => True,
         Frame => (Titled (" Conversation ", Rounded) with delta Border_Style => (Fg => Accent, others => <>)),
         others => <>);
      Box   : constant Block :=
        (Titled (" Message ", Rounded) with delta Border_Style => (Fg => Accent, others => <>));
      Inside : constant Rect := Inner (Talk.Frame, Rows (2));
      Cx     : Coord;
   begin
      --  Title bar.
      Set_Style (Frame, Rows (1), (Bg => Rgb (40, 44, 60), others => <>));
      Set_String (Frame, 1, Rows (1).Y, "Fenestra — a terminal UI library in Ada",
                  (Fg => White, Bg => Rgb (40, 44, 60), Bold => True, others => <>), Rows (1).Width);

      --  Conversation, scrolled to the end unless Page Up moved it.
      if Inside.Width > 0 then
         declare
            Total : constant Natural := Line_Count (Talk, Inside.Width);
            Last  : constant Natural := (if Total > Inside.Height then Total - Inside.Height else 0);
         begin
            Back := Natural'Min (Back, Last);
            Talk.Scroll := Last - Back;
         end;
      end if;
      Render (Talk, Rows (2), Frame);

      --  Input box.
      Render (Box, Rows (3), Frame);
      Render (Field, Inner (Box, Rows (3)), Frame, Plain, Cx);

      --  Status line.
      Set_String (Frame, 1, Rows (4).Y,
                  "Enter send · PgUp/PgDn scroll · Esc quit · " & Natural'Image (Natural (Log.Length)) & " lines",
                  Muted, Rows (4).Width);

      Draw (T, Frame, Cursor => (True, Cx, Inner (Box, Rows (3)).Y));
   end Draw_Frame;

begin
   Say ("Fenestra", Them, "Hello. Type something and press Enter; I will echo it.");
   Say ("Fenestra", Them, "Wide text works too: 日本語のテキスト, emoji 🌍🚀, accents é ñ ü.");
   Enter (T);
   begin
      while not Quit loop
         Draw_Frame;
         Next_Event (T, 1000, E);
         if E.Kind = Key_Press then
            case E.K.Code is
               when Esc => Quit := True;
               when Char =>
                  if E.K.Ctrl and then E.K.Ch = Character'Pos ('c') then
                     Quit := True;
                  elsif not E.K.Ctrl then
                     Insert (Field, UTF8.Encode (E.K.Ch));
                  end if;
               when Enter =>
                  declare
                     Msg : constant String := Take (Field);
                  begin
                     if Msg'Length > 0 then
                        Say ("You", You, Msg);
                        Say ("Fenestra", Them, "You said """ & Msg & """ (" &
                             Natural'Image (UTF8.Width (Msg)) & " cells wide).");
                        Back := 0;
                     end if;
                  end;
               when Backspace => Backspace (Field);
               when Delete    => Delete (Field);
               when Left      => Move_Left (Field);
               when Right     => Move_Right (Field);
               when Home      => Home (Field);
               when End_Key   => End_Of_Line (Field);
               when Page_Up   => Back := Back + 5;
               when Page_Down => Back := (if Back > 5 then Back - 5 else 0);
               when others    => null;
            end case;
         end if;
      end loop;
      Leave (T);
   exception
      when others =>
         Leave (T);
         raise;
   end;
end Chat_Demo;
