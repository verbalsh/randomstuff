with Ada.Containers.Indefinite_Vectors;
with Ada.Directories;
with Ada.Strings.Unbounded;
with Directory_List;

package body Directory_List is

   use Ada.Strings.Unbounded;

   package Name_Vectors is new Ada.Containers.Indefinite_Vectors
     (Index_Type   => Positive,
      Element_Type => Unbounded_String,
      "="          => "=");

   function Less (Left, Right : Unbounded_String) return Boolean is
   begin
      return To_String (Left) < To_String (Right);
   end Less;

   function Read_Files return File_Names is
      Names   : Name_Vectors.Vector;
      Search  : Ada.Directories.Search_Type;
      Dir_Entry : Ada.Directories.Directory_Entry_Type;
   begin
      Ada.Directories.Start_Search (Search, ".", "*");

      while Ada.Directories.More_Entries (Search) loop
         Ada.Directories.Get_Next_Entry (Search, Dir_Entry);

         declare
            Name : constant String := Ada.Directories.Simple_Name (Dir_Entry);
         begin
            if Name /= "." and then Name /= ".." then
               if not (Name'Length > 4 and then Name (Name'Last - 3 .. Name'Last) = ".ntf")
               then
                  Names.Append (To_Unbounded_String (Name));
               end if;
            end if;
         end;
      end loop;

      Ada.Directories.End_Search (Search);

      for I in 1 .. Names.Last_Index loop
         for J in I + 1 .. Names.Last_Index loop
            if not Less (Names (I), Names (J)) then
               declare
                  Temp : constant Unbounded_String := Names (I);
               begin
                  Names (I) := Names (J);
                  Names (J) := Temp;
               end;
            end if;
         end loop;
      end loop;

      if Names.Is_Empty then
         return (1 => To_Unbounded_String ("(empty directory)"));
      end if;

      declare
         Files : File_Names (1 .. Names.Last_Index);
      begin
         for I in 1 .. Names.Last_Index loop
            Files (I) := Names (I);
         end loop;

         return Files;
      end;
   end Read_Files;

end Directory_List;
