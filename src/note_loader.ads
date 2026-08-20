with Ada.Strings.Unbounded;

package Note_Loader is

   -- Load note text for File_Name from "<File_Name>.ntf" in Current_Directory.
   function Load_Note (File_Name : String) return Ada.Strings.Unbounded.Unbounded_String;

end Note_Loader;
