# About Us screen editing guide

Open `scenes/AboutUs.tscn` in Godot. The screen is full-screen and all visible text is a separate Label node, so it can be edited directly in the Inspector. The developer portraits are separate TextureRect nodes using the cropped photos from the supplied About screenshot.

Main nodes:
- `Title`, `DeveloperHeading`, `AzamName`, `AzamNIM`, `AzamProgram`, `AdeName`, `AdeNIM`, `AdeProgram`
- `PracticumHeading`, `AssistantOneName`, `AssistantOneNIM`, `AssistantTwoName`, `AssistantTwoNIM`
- `InstructorHeading`, `InstructorName`, `InstructorNIP`, `InstitutionHeading`, `InstitutionName`
- `CloseButton` returns to `MainMenu.tscn`; Esc does the same.

The ending's former top HUD bar was removed from `scenes/Ending.tscn` and all related script bindings were removed. The three supplied ending images and dialogue sequence remain.
