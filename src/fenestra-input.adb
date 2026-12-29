with Fenestra.UTF8;

package body Fenestra.Input with SPARK_Mode is

   Escape : constant Character := Character'Val (27);

   function Pos (C : Character) return Natural is (Character'Pos (C));

   --  xterm's modifier parameter: 1 + (1 Shift, 2 Alt, 4 Ctrl).
   procedure Apply_Modifier (K : in out Key; M : Natural) is
      Bits : constant Natural := (if M > 0 then M - 1 else 0);
   begin
      K.Shift := Bits mod 2 = 1;
      K.Alt := Bits / 2 mod 2 = 1;
      K.Ctrl := Bits / 4 mod 2 = 1;
   end Apply_Modifier;

   procedure Letter_Key (C : Character; K : out Key; Found : out Boolean) is
   begin
      K := (others => <>);
      Found := True;
      case C is
         when 'A' => K.Code := Up;
         when 'B' => K.Code := Down;
         when 'C' => K.Code := Right;
         when 'D' => K.Code := Left;
         when 'H' => K.Code := Home;
         when 'F' => K.Code := End_Key;
         when 'P' => K.Code := F1;
         when 'Q' => K.Code := F2;
         when 'R' => K.Code := F3;
         when 'S' => K.Code := F4;
         when 'Z' => K.Code := Back_Tab; K.Shift := True;
         when others => Found := False;
      end case;
   end Letter_Key;

   procedure Tilde_Key (N : Natural; K : out Key; Found : out Boolean) is
   begin
      K := (others => <>);
      Found := True;
      case N is
         when 1 | 7  => K.Code := Home;
         when 2      => K.Code := Insert;
         when 3      => K.Code := Delete;
         when 4 | 8  => K.Code := End_Key;
         when 5      => K.Code := Page_Up;
         when 6      => K.Code := Page_Down;
         when 11     => K.Code := F1;
         when 12     => K.Code := F2;
         when 13     => K.Code := F3;
         when 14     => K.Code := F4;
         when 15     => K.Code := F5;
         when 17     => K.Code := F6;
         when 18     => K.Code := F7;
         when 19     => K.Code := F8;
         when 20     => K.Code := F9;
         when 21     => K.Code := F10;
         when 23     => K.Code := F11;
         when 24     => K.Code := F12;
         when others => Found := False;
      end case;
   end Tilde_Key;

   --  CSI: ESC [ params final. S (S'First) is ESC, S (S'First + 1) is '['.
   procedure Parse_CSI (S : String; K : out Key; Used : out Natural; Result : out Parse_Result)
   with Pre  => S'Length >= 2 and then S'Last < Integer'Last,
        Post => Used <= S'Length and then (if Result /= Incomplete then Used >= 1)
   is
      I      : Positive := S'First + 2;
      P1, P2 : Natural := 0;
      Second : Boolean := False;
      Found  : Boolean;
   begin
      K := (others => <>);
      Used := 0;
      loop
         pragma Loop_Invariant (I in S'First + 2 .. S'Last + 1 and then P1 <= 1000 and then P2 <= 1000);
         pragma Loop_Variant (Increases => I);
         if I > S'Last then
            Result := Incomplete;
            return;
         end if;
         exit when Pos (S (I)) in 16#40# .. 16#7E#;
         if S (I) in '0' .. '9' then
            if Second then
               P2 := Natural'Min (P2 * 10 + Pos (S (I)) - Pos ('0'), 1000);
            else
               P1 := Natural'Min (P1 * 10 + Pos (S (I)) - Pos ('0'), 1000);
            end if;
         elsif S (I) = ';' then
            Second := True;
         end if;
         I := I + 1;
      end loop;
      Used := I - S'First + 1;
      if S (I) = '~' then
         Tilde_Key (P1, K, Found);
      else
         Letter_Key (S (I), K, Found);
      end if;
      if Found then
         if P2 > 0 then
            Apply_Modifier (K, P2);
         end if;
         Result := Parsed;
      else
         Result := Unknown;
      end if;
   end Parse_CSI;

   procedure Parse (S : String; K : out Key; Used : out Natural; Result : out Parse_Result) is
      B : constant Natural := Pos (S (S'First));
   begin
      K := (others => <>);
      Used := 1;
      Result := Parsed;
      if B = 13 or else B = 10 then
         K.Code := Enter;
      elsif B = 9 then
         K.Code := Tab;
      elsif B = 127 or else B = 8 then
         K.Code := Backspace;
      elsif B = 27 then
         if S'Length = 1 then
            Result := Incomplete;
         elsif S (S'First + 1) = '[' then
            Parse_CSI (S, K, Used, Result);
         elsif S (S'First + 1) = 'O' then
            if S'Length = 2 then
               Result := Incomplete;
            else
               declare
                  Found : Boolean;
               begin
                  Letter_Key (S (S'First + 2), K, Found);
                  Used := 3;
                  Result := (if Found then Parsed else Unknown);
               end;
            end if;
         elsif S (S'First + 1) = Escape then
            K.Code := Esc;   --  ESC ESC: the first is a lone Esc
         else
            --  Alt + the key that follows.
            Parse (S (S'First + 1 .. S'Last), K, Used, Result);
            K.Alt := True;
            Used := Used + 1;
         end if;
      elsif B = 0 then
         K := (Code => Char, Ch => 32, Ctrl => True, others => <>);
      elsif B < 32 then
         K := (Code => Char, Ch => Code_Point (B + 96), Ctrl => True, others => <>);
      elsif B < 128 then
         K.Ch := Code_Point (B);
      else
         declare
            Need : constant Natural :=
              (if B in 16#C2# .. 16#DF# then 2
               elsif B in 16#E0# .. 16#EF# then 3
               elsif B in 16#F0# .. 16#F4# then 4
               else 0);
            C    : Code_Point;
            Next : Positive;
         begin
            if Need = 0 then
               Result := Unknown;
            elsif S'Length < Need then
               Result := Incomplete;
            else
               UTF8.Decode (S, S'First, C, Next);
               if C = UTF8.Replacement and then Next = S'First + 1 then
                  Result := Unknown;
               else
                  K.Ch := C;
                  Used := Next - S'First;
               end if;
            end if;
         end;
      end if;
   end Parse;

end Fenestra.Input;
