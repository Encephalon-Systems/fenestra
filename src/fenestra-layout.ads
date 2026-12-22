--  Splitting an area into pieces, as ratatui::layout::Layout, with a
--  simple, predictable rule in place of ratatui's constraint solver:
--
--  1. Length (N) takes N cells, Percentage (P) takes P% of the area
--     (rounded down), Min (N) takes N cells, Fill (W) takes nothing yet.
--  2. If that is more than the area, pieces are cut from the last one
--     backwards until it fits.
--  3. What remains is shared among the Fill pieces in proportion to their
--     weights, or, if there are none, among the Min pieces equally; the
--     last such piece takes any remainder of the division.
with Fenestra.Geometry; use Fenestra.Geometry;

package Fenestra.Layout is

   type Direction is (Vertical, Horizontal);

   type Constraint_Kind is (Length, Percentage, Min, Fill);

   type Constraint is record
      Kind  : Constraint_Kind := Fill;
      Value : Natural := 1;
   end record;

   function Length (N : Natural) return Constraint is ((Length, N));
   function Percentage (P : Natural) return Constraint is ((Percentage, Natural'Min (P, 100)));
   function Min (N : Natural) return Constraint is ((Min, N));
   function Fill (Weight : Positive := 1) return Constraint is ((Fill, Weight));

   type Constraint_Array is array (Positive range <>) of Constraint;
   type Rect_Array is array (Positive range <>) of Rect;

   function Split (Area : Rect; Dir : Direction; Parts : Constraint_Array) return Rect_Array
   with Pre  => Valid (Area),
        Post => Split'Result'Length = Parts'Length
                and then (for all R of Split'Result => Valid (R) and then Within (R, Area));

end Fenestra.Layout;
