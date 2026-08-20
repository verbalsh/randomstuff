with Ada.Strings.Unbounded;

package Directory_List is

   subtype File_Index is Positive;

   type File_Names is array (File_Index range <>) of Ada.Strings.Unbounded.Unbounded_String;

   function Read_Files return File_Names;

end Directory_List;
