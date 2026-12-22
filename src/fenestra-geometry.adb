package body Fenestra.Geometry with SPARK_Mode is

   function Intersection (A, B : Rect) return Rect is
      X0 : constant Coord := Natural'Max (A.X, B.X);
      Y0 : constant Coord := Natural'Max (A.Y, B.Y);
      X1 : constant Coord := Natural'Min (Right (A), Right (B));
      Y1 : constant Coord := Natural'Min (Bottom (A), Bottom (B));
   begin
      if X1 <= X0 or else Y1 <= Y0 then
         return (X => A.X, Y => A.Y, Width => 0, Height => 0);
      end if;
      return (X => X0, Y => Y0, Width => X1 - X0, Height => Y1 - Y0);
   end Intersection;

   function Inner (R : Rect; Margin : Coord) return Rect is
   begin
      if R.Width <= 2 * Margin or else R.Height <= 2 * Margin then
         return (X => R.X, Y => R.Y, Width => 0, Height => 0);
      end if;
      return (X      => R.X + Margin, Y => R.Y + Margin,
              Width  => R.Width - 2 * Margin, Height => R.Height - 2 * Margin);
   end Inner;

   function Take_Left (R : Rect; N : Coord) return Rect is
     ((R.X, R.Y, Natural'Min (N, R.Width), R.Height));

   function Drop_Left (R : Rect; N : Coord) return Rect is
      K : constant Coord := Natural'Min (N, R.Width);
   begin
      return (R.X + K, R.Y, R.Width - K, R.Height);
   end Drop_Left;

   function Take_Top (R : Rect; N : Coord) return Rect is
     ((R.X, R.Y, R.Width, Natural'Min (N, R.Height)));

   function Drop_Top (R : Rect; N : Coord) return Rect is
      K : constant Coord := Natural'Min (N, R.Height);
   begin
      return (R.X, R.Y + K, R.Width, R.Height - K);
   end Drop_Top;

end Fenestra.Geometry;
