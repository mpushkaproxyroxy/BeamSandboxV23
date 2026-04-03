# BeamSandboxV23

Interactive MATLAB beam sandbox with advanced V2.3 features.

## Included V2.1 Features
- multiple point loads
- rectangular tube section
- channel section

## Included V2.2 Features
- slider-based live load movement
- stress distribution plot across section

## Included V2.3 Features
- side-by-side comparison tab
- built-in common section tables
  - W-shapes
  - HSS sections

## Additional Supported Features
- rectangle, solid circle, hollow circle, I-beam
- simply supported and cantilever beams
- point loads and UDLs
- steel, aluminum, wood, custom material
- shear, moment, deflection, stress, and factor of safety outputs

## Run
Open MATLAB in this folder and run:

```matlab
run_BeamSandboxV23
```

## Notes
This is a screening / teaching tool built on linear elastic beam theory and strong-axis bending assumptions.


## Fixed Version Note
This package includes a startup fix for MATLAB struct initialization in `createStandardSections`.
