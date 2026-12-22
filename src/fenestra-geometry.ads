--  Rectangles of terminal cells. SPARK: gnatprove shows no overflow, and
--  that every derived rectangle lies inside the one it came from.
package Fenestra.Geometry with SPARK_Mode, Pure is

   Max_Extent : constant := 2 ** 15 - 1;   --  a terminal's largest side
   subtype Coord is Natural range 0 .. Max_Extent;

   type Rect is record
      X, Y          : Coord := 0;
      Width, Height : Coord := 0;
   end record;

   function Valid (R : Rect) return Boolean is
     (R.X + R.Width <= Max_Extent and then R.Y + R.Height <= Max_Extent);

   function Right (R : Rect) return Coord is (R.X + R.Width)
   with Pre => Valid (R);
   function Bottom (R : Rect) return Coord is (R.Y + R.Height)
   with Pre => Valid (R);

   function Is_Empty (R : Rect) return Boolean is (R.Width = 0 or else R.Height = 0);
   function Area (R : Rect) return Natural is (R.Width * R.Height);

   function Contains (R : Rect; X, Y : Coord) return Boolean is
     (X >= R.X and then Y >= R.Y and then X < R.X + R.Width and then Y < R.Y + R.Height)
   with Pre => Valid (R);

   --  Inner (R) is within Outer: every cell of one is a cell of the other.
   function Within (Inner, Outer : Rect) return Boolean is
     (Inner.X >= Outer.X and then Inner.Y >= Outer.Y
      and then Inner.X + Inner.Width <= Outer.X + Outer.Width
      and then Inner.Y + Inner.Height <= Outer.Y + Outer.Height)
   with Pre => Valid (Inner) and then Valid (Outer);

   --  The cells both rectangles cover: empty if none (at A's corner, which
   --  need not lie in B: disjoint rectangles share no position at all).
   function Intersection (A, B : Rect) return Rect
   with Pre  => Valid (A) and then Valid (B),
        Post => Valid (Intersection'Result) and then Within (Intersection'Result, A)
                and then (Is_Empty (Intersection'Result) or else Within (Intersection'Result, B));

   --  R shrunk by Margin cells on every side (empty when it does not fit).
   function Inner (R : Rect; Margin : Coord) return Rect
   with Pre  => Valid (R),
        Post => Valid (Inner'Result) and then Within (Inner'Result, R);

   --  The leftmost N columns, or the topmost N rows, and what remains.
   function Take_Left (R : Rect; N : Coord) return Rect
   with Pre => Valid (R), Post => Valid (Take_Left'Result) and then Within (Take_Left'Result, R);
   function Drop_Left (R : Rect; N : Coord) return Rect
   with Pre => Valid (R), Post => Valid (Drop_Left'Result) and then Within (Drop_Left'Result, R);
   function Take_Top (R : Rect; N : Coord) return Rect
   with Pre => Valid (R), Post => Valid (Take_Top'Result) and then Within (Take_Top'Result, R);
   function Drop_Top (R : Rect; N : Coord) return Rect
   with Pre => Valid (R), Post => Valid (Drop_Top'Result) and then Within (Drop_Top'Result, R);

end Fenestra.Geometry;
