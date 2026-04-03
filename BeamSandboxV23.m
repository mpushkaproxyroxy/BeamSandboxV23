
classdef BeamSandboxV23 < matlab.apps.AppBase
    % BeamSandboxV23
    % V2.3 interactive beam sandbox with:
    % 2.1 multiple point loads, rectangular tube, channel section
    % 2.2 slider-based live load movement, stress distribution plot
    % 2.3 comparison tab, built-in common section tables (W-shapes + tubes)
    %
    % Assumptions:
    % - Linear elastic Euler-Bernoulli beam theory
    % - Strong-axis bending only
    % - Point loads and uniform distributed loads
    % - Simply supported and cantilever supports
    % - Numerical integration used for general load combinations
    %
    % Run:
    %   app = BeamSandboxV23;

    properties (Access = public)
        UIFigure matlab.ui.Figure
        TabGroup matlab.ui.container.TabGroup
        MainTab matlab.ui.container.Tab
        CompareTab matlab.ui.container.Tab
        DatabaseTab matlab.ui.container.Tab

        % Main tab layout
        MainGrid matlab.ui.container.GridLayout
        LeftPanel matlab.ui.container.Panel
        CenterPanel matlab.ui.container.Panel
        RightPanel matlab.ui.container.Panel

        % Main controls
        SectionModeDropDown matlab.ui.control.DropDown
        SectionDropDown matlab.ui.control.DropDown
        StandardSectionDropDown matlab.ui.control.DropDown
        MaterialDropDown matlab.ui.control.DropDown
        SupportDropDown matlab.ui.control.DropDown
        LengthField matlab.ui.control.NumericEditField

        WidthField matlab.ui.control.NumericEditField
        HeightField matlab.ui.control.NumericEditField
        OuterDField matlab.ui.control.NumericEditField
        InnerDField matlab.ui.control.NumericEditField
        TubeBField matlab.ui.control.NumericEditField
        TubeHField matlab.ui.control.NumericEditField
        TubeTField matlab.ui.control.NumericEditField
        ChannelBField matlab.ui.control.NumericEditField
        ChannelHField matlab.ui.control.NumericEditField
        ChannelTfField matlab.ui.control.NumericEditField
        ChannelTwField matlab.ui.control.NumericEditField
        FlangeWidthField matlab.ui.control.NumericEditField
        FlangeThicknessField matlab.ui.control.NumericEditField
        WebThicknessField matlab.ui.control.NumericEditField
        WebHeightField matlab.ui.control.NumericEditField

        EField matlab.ui.control.NumericEditField
        YieldField matlab.ui.control.NumericEditField
        DensityField matlab.ui.control.NumericEditField

        LoadTable matlab.ui.control.Table
        AddPointLoadButton matlab.ui.control.Button
        AddUDLButton matlab.ui.control.Button
        DeleteLoadButton matlab.ui.control.Button
        ClearLoadsButton matlab.ui.control.Button

        SelectedLoadDropDown matlab.ui.control.DropDown
        LoadPositionSlider matlab.ui.control.Slider
        LoadPositionLabel matlab.ui.control.Label

        ComputeButton matlab.ui.control.Button
        ResetButton matlab.ui.control.Button
        ScenarioDropDown matlab.ui.control.DropDown

        % Main axes
        SketchAxes matlab.ui.control.UIAxes
        ShearAxes matlab.ui.control.UIAxes
        MomentAxes matlab.ui.control.UIAxes
        DeflectionAxes matlab.ui.control.UIAxes
        StressAxes matlab.ui.control.UIAxes

        % Main outputs
        ResultsTable matlab.ui.control.Table
        InterpretationArea matlab.ui.control.TextArea
        StatusLamp matlab.ui.control.Lamp
        StatusLabel matlab.ui.control.Label

        % Compare tab controls
        CompareGrid matlab.ui.container.GridLayout
        CompareLeftPanel matlab.ui.container.Panel
        CompareCenterPanel matlab.ui.container.Panel
        CompareRightPanel matlab.ui.container.Panel
        CompareConfigTable matlab.ui.control.Table
        RunCompareButton matlab.ui.control.Button
        CompareResultsTable matlab.ui.control.Table
        CompareAxes matlab.ui.control.UIAxes
        CompareTextArea matlab.ui.control.TextArea

        % Database tab
        DatabaseGrid matlab.ui.container.GridLayout
        DatabaseTextArea matlab.ui.control.TextArea
        WShapeTable matlab.ui.control.Table
        HSSTable matlab.ui.control.Table
    end

    properties (Access = private)
        LastResults struct = struct()
        StandardSections struct
    end

    methods (Access = public)
        function app = BeamSandboxV23
            createStandardSections(app);
            createComponents(app);
            seedDefaultLoads(app);
            applyMaterialPreset(app);
            applyScenarioPreset(app);
            updateGeometryUI(app);
            updateSelectedLoadDropdown(app);
            computeNow(app);
        end

        function delete(app)
            if isvalid(app.UIFigure)
                delete(app.UIFigure);
            end
        end
    end

    methods (Access = private)

        function createStandardSections(app)
            % Small built-in tables for V2.3 demo
            app.StandardSections = struct();
            app.StandardSections.W = struct( ...
                'names', {{'W8x10','W10x12','W12x26'}}, ...
                'A', [0.00189, 0.00228, 0.00494], ...
                'I', [2.51e-5, 4.46e-5, 1.99e-4], ...
                'S', [6.17e-4, 8.77e-4, 2.86e-3], ...
                'depth', [0.203, 0.254, 0.305], ...
                'weight', [14.9, 17.9, 38.7] ... % kg/m approx
                );

            app.StandardSections.HSS = struct( ...
                'names', {{'HSS 4x4x1/4','HSS 6x4x1/4','HSS 8x4x3/8'}}, ...
                'A', [0.00223, 0.00284, 0.00431], ...
                'I', [5.22e-6, 1.15e-5, 3.11e-5], ...
                'S', [2.57e-4, 3.77e-4, 7.65e-4], ...
                'depth', [0.102, 0.152, 0.203], ...
                'weight', [17.5, 22.3, 33.8] ...
                );
        end

        function createComponents(app)
            app.UIFigure = uifigure('Name','Beam Sandbox V2.3','Position',[20 20 1700 960]);

            app.TabGroup = uitabgroup(app.UIFigure,'Position',[1 1 1698 958]);
            app.MainTab = uitab(app.TabGroup,'Title','Main Solver');
            app.CompareTab = uitab(app.TabGroup,'Title','Comparison Mode');
            app.DatabaseTab = uitab(app.TabGroup,'Title','Standard Sections');

            %% Main tab
            app.MainGrid = uigridlayout(app.MainTab,[1 3]);
            app.MainGrid.ColumnWidth = {430,'1x',380};

            app.LeftPanel = uipanel(app.MainGrid,'Title','Inputs');
            app.LeftPanel.Layout.Column = 1;
            app.CenterPanel = uipanel(app.MainGrid,'Title','Diagrams and Stress');
            app.CenterPanel.Layout.Column = 2;
            app.RightPanel = uipanel(app.MainGrid,'Title','Results');
            app.RightPanel.Layout.Column = 3;

            gl = uigridlayout(app.LeftPanel,[36 2]);
            gl.RowHeight = repmat({24},1,36);
            gl.ColumnWidth = {185,'1x'};

            uilabel(gl,'Text','Scenario');
            app.ScenarioDropDown = uidropdown(gl,'Items',{'Custom','Steel Rectangle Demo','Multi-Load Tube Demo','Cantilever Circle Demo','Standard W-Shape Demo'},...
                'Value','Steel Rectangle Demo','ValueChangedFcn',@(s,e)applyScenarioPreset(app));

            uilabel(gl,'Text','Section Mode');
            app.SectionModeDropDown = uidropdown(gl,'Items',{'Custom Geometry','Standard Section Table'},...
                'Value','Custom Geometry','ValueChangedFcn',@(s,e)onSectionModeChanged(app));

            uilabel(gl,'Text','Custom Section');
            app.SectionDropDown = uidropdown(gl,'Items',{'Rectangle','Solid Circle','Hollow Circle','I-Beam','Rectangular Tube','Channel'},...
                'Value','Rectangle','ValueChangedFcn',@(s,e)onSectionChanged(app));

            uilabel(gl,'Text','Standard Section');
            app.StandardSectionDropDown = uidropdown(gl,'Items',{'W8x10','W10x12','W12x26','HSS 4x4x1/4','HSS 6x4x1/4','HSS 8x4x3/8'},...
                'Value','W8x10','ValueChangedFcn',@(s,e)computeNow(app));

            uilabel(gl,'Text','Material');
            app.MaterialDropDown = uidropdown(gl,'Items',{'Steel','Aluminum','Wood','Custom'},...
                'Value','Steel','ValueChangedFcn',@(s,e)onMaterialChanged(app));

            uilabel(gl,'Text','Support');
            app.SupportDropDown = uidropdown(gl,'Items',{'Simply Supported','Cantilever'},...
                'Value','Simply Supported','ValueChangedFcn',@(s,e)computeNow(app));

            uilabel(gl,'Text','Beam Length L (m)');
            app.LengthField = uieditfield(gl,'numeric','Value',5,'Limits',[0.05 100],...
                'ValueDisplayFormat','%.5f','ValueChangedFcn',@(s,e)computeNow(app));

            % Section dimensions
            uilabel(gl,'Text','Rectangle Width b (m)');
            app.WidthField = uieditfield(gl,'numeric','Value',0.05,'Limits',[1e-4 10],...
                'ValueDisplayFormat','%.5f','ValueChangedFcn',@(s,e)computeNow(app));

            uilabel(gl,'Text','Rectangle Height h (m)');
            app.HeightField = uieditfield(gl,'numeric','Value',0.15,'Limits',[1e-4 10],...
                'ValueDisplayFormat','%.5f','ValueChangedFcn',@(s,e)computeNow(app));

            uilabel(gl,'Text','Outer Diameter Do (m)');
            app.OuterDField = uieditfield(gl,'numeric','Value',0.12,'Limits',[1e-4 10],...
                'ValueDisplayFormat','%.5f','ValueChangedFcn',@(s,e)computeNow(app));

            uilabel(gl,'Text','Inner Diameter Di (m)');
            app.InnerDField = uieditfield(gl,'numeric','Value',0.08,'Limits',[0 10],...
                'ValueDisplayFormat','%.5f','ValueChangedFcn',@(s,e)computeNow(app));

            uilabel(gl,'Text','Tube Width b (m)');
            app.TubeBField = uieditfield(gl,'numeric','Value',0.10,'Limits',[1e-4 10],...
                'ValueDisplayFormat','%.5f','ValueChangedFcn',@(s,e)computeNow(app));

            uilabel(gl,'Text','Tube Height h (m)');
            app.TubeHField = uieditfield(gl,'numeric','Value',0.16,'Limits',[1e-4 10],...
                'ValueDisplayFormat','%.5f','ValueChangedFcn',@(s,e)computeNow(app));

            uilabel(gl,'Text','Tube Thickness t (m)');
            app.TubeTField = uieditfield(gl,'numeric','Value',0.008,'Limits',[1e-4 10],...
                'ValueDisplayFormat','%.5f','ValueChangedFcn',@(s,e)computeNow(app));

            uilabel(gl,'Text','Channel Width b (m)');
            app.ChannelBField = uieditfield(gl,'numeric','Value',0.08,'Limits',[1e-4 10],...
                'ValueDisplayFormat','%.5f','ValueChangedFcn',@(s,e)computeNow(app));

            uilabel(gl,'Text','Channel Height h (m)');
            app.ChannelHField = uieditfield(gl,'numeric','Value',0.16,'Limits',[1e-4 10],...
                'ValueDisplayFormat','%.5f','ValueChangedFcn',@(s,e)computeNow(app));

            uilabel(gl,'Text','Channel Flange tf (m)');
            app.ChannelTfField = uieditfield(gl,'numeric','Value',0.012,'Limits',[1e-4 10],...
                'ValueDisplayFormat','%.5f','ValueChangedFcn',@(s,e)computeNow(app));

            uilabel(gl,'Text','Channel Web tw (m)');
            app.ChannelTwField = uieditfield(gl,'numeric','Value',0.008,'Limits',[1e-4 10],...
                'ValueDisplayFormat','%.5f','ValueChangedFcn',@(s,e)computeNow(app));

            uilabel(gl,'Text','I-Beam Flange Width bf (m)');
            app.FlangeWidthField = uieditfield(gl,'numeric','Value',0.16,'Limits',[1e-4 10],...
                'ValueDisplayFormat','%.5f','ValueChangedFcn',@(s,e)computeNow(app));

            uilabel(gl,'Text','I-Beam Flange Thickness tf (m)');
            app.FlangeThicknessField = uieditfield(gl,'numeric','Value',0.015,'Limits',[1e-4 10],...
                'ValueDisplayFormat','%.5f','ValueChangedFcn',@(s,e)computeNow(app));

            uilabel(gl,'Text','I-Beam Web Thickness tw (m)');
            app.WebThicknessField = uieditfield(gl,'numeric','Value',0.010,'Limits',[1e-4 10],...
                'ValueDisplayFormat','%.5f','ValueChangedFcn',@(s,e)computeNow(app));

            uilabel(gl,'Text','I-Beam Web Height hw (m)');
            app.WebHeightField = uieditfield(gl,'numeric','Value',0.18,'Limits',[1e-4 10],...
                'ValueDisplayFormat','%.5f','ValueChangedFcn',@(s,e)computeNow(app));

            uilabel(gl,'Text','Elastic Modulus E (Pa)');
            app.EField = uieditfield(gl,'numeric','Value',200e9,'ValueDisplayFormat','%.4e',...
                'ValueChangedFcn',@(s,e)computeNow(app));

            uilabel(gl,'Text','Yield Strength Sy (Pa)');
            app.YieldField = uieditfield(gl,'numeric','Value',250e6,'ValueDisplayFormat','%.4e',...
                'ValueChangedFcn',@(s,e)computeNow(app));

            uilabel(gl,'Text','Density rho (kg/m^3)');
            app.DensityField = uieditfield(gl,'numeric','Value',7850,'ValueDisplayFormat','%.4f',...
                'ValueChangedFcn',@(s,e)computeNow(app));

            uilabel(gl,'Text','Selected Load');
            app.SelectedLoadDropDown = uidropdown(gl,'Items',{'Load 1'},'Value','Load 1',...
                'ValueChangedFcn',@(s,e)syncSliderFromSelectedLoad(app));

            uilabel(gl,'Text','Move Selected Load');
            sliderPanel = uipanel(gl,'BorderType','none');
            sgl = uigridlayout(sliderPanel,[1 2]);
            sgl.ColumnWidth = {'1x',65};
            app.LoadPositionSlider = uislider(sgl,'Limits',[0 5],'Value',2,...
                'ValueChangingFcn',@(s,e)moveSelectedLoad(app,e.Value),...
                'ValueChangedFcn',@(s,e)moveSelectedLoad(app,s.Value));
            app.LoadPositionLabel = uilabel(sgl,'Text','2.000 m');

            app.ComputeButton = uibutton(gl,'Text','COMPUTE','ButtonPushedFcn',@(s,e)computeNow(app));
            app.ComputeButton.Layout.Column = [1 2];

            app.ResetButton = uibutton(gl,'Text','RESET / DEFAULT LOADS','ButtonPushedFcn',@(s,e)resetAll(app));
            app.ResetButton.Layout.Column = [1 2];

            % Load table area
            loadPanel = uipanel(gl,'Title','Load Manager');
            loadPanel.Layout.Column = [1 2];
            loadPanel.Layout.Row = [33 36];
            lgl = uigridlayout(loadPanel,[3 2]);
            lgl.RowHeight = {'1x',24,24};
            lgl.ColumnWidth = {'1x','1x'};

            app.LoadTable = uitable(lgl);
            app.LoadTable.Layout.Column = [1 2];
            app.LoadTable.ColumnName = {'Type','Magnitude','x1','x2'};
            app.LoadTable.ColumnEditable = [true true true true];
            app.LoadTable.CellEditCallback = @(s,e)onLoadTableEdited(app);

            app.AddPointLoadButton = uibutton(lgl,'Text','Add Point Load','ButtonPushedFcn',@(s,e)addPointLoad(app));
            app.AddUDLButton = uibutton(lgl,'Text','Add UDL','ButtonPushedFcn',@(s,e)addUDL(app));
            app.DeleteLoadButton = uibutton(lgl,'Text','Delete Selected','ButtonPushedFcn',@(s,e)deleteSelectedLoad(app));
            app.ClearLoadsButton = uibutton(lgl,'Text','Clear Loads','ButtonPushedFcn',@(s,e)clearLoads(app));

            % Center panel
            gc = uigridlayout(app.CenterPanel,[5 1]);
            gc.RowHeight = {'0.9x','0.9x','0.9x','0.9x','1.1x'};

            app.SketchAxes = uiaxes(gc); title(app.SketchAxes,'Beam and Loads'); xlabel(app.SketchAxes,'x (m)'); ylabel(app.SketchAxes,'Sketch'); grid(app.SketchAxes,'on');
            app.ShearAxes = uiaxes(gc); title(app.ShearAxes,'Shear Force Diagram'); xlabel(app.ShearAxes,'x (m)'); ylabel(app.ShearAxes,'V (N)'); grid(app.ShearAxes,'on');
            app.MomentAxes = uiaxes(gc); title(app.MomentAxes,'Bending Moment Diagram'); xlabel(app.MomentAxes,'x (m)'); ylabel(app.MomentAxes,'M (N·m)'); grid(app.MomentAxes,'on');
            app.DeflectionAxes = uiaxes(gc); title(app.DeflectionAxes,'Deflection Curve'); xlabel(app.DeflectionAxes,'x (m)'); ylabel(app.DeflectionAxes,'v (m)'); grid(app.DeflectionAxes,'on');
            app.StressAxes = uiaxes(gc); title(app.StressAxes,'Stress Distribution at Max Moment Section'); xlabel(app.StressAxes,'Section x-axis'); ylabel(app.StressAxes,'Section y-axis'); grid(app.StressAxes,'on');

            % Right panel
            gr = uigridlayout(app.RightPanel,[4 1]);
            gr.RowHeight = {40,300,220,'1x'};
            topStatus = uipanel(gr,'BorderType','none');
            tgl = uigridlayout(topStatus,[1 3]); tgl.ColumnWidth = {40,140,'1x'};
            app.StatusLamp = uilamp(tgl,'Color',[0 0.8 0]);
            app.StatusLabel = uilabel(tgl,'Text','STATUS: SAFE','FontWeight','bold');
            uilabel(tgl,'Text','V2.3 | Screening / teaching tool');

            app.ResultsTable = uitable(gr);
            app.ResultsTable.ColumnName = {'Quantity','Value','Units','Interpretation'};
            app.ResultsTable.RowName = {};
            app.ResultsTable.ColumnWidth = {140,95,70,320};

            app.InterpretationArea = uitextarea(gr,'Editable','off');

            notesArea = uitextarea(gr,'Editable','off');
            notesArea.Value = {...
                'V2.3 includes:',...
                '- multiple loads', ...
                '- rectangular tube + channel', ...
                '- stress distribution plot', ...
                '- side-by-side comparison mode', ...
                '- standard section tables', ...
                'Use the comparison tab to compare two scenarios.'};

            %% Comparison tab
            app.CompareGrid = uigridlayout(app.CompareTab,[1 3]);
            app.CompareGrid.ColumnWidth = {380,'1x',430};

            app.CompareLeftPanel = uipanel(app.CompareGrid,'Title','Scenario Definitions');
            app.CompareLeftPanel.Layout.Column = 1;
            app.CompareCenterPanel = uipanel(app.CompareGrid,'Title','Comparison Plot');
            app.CompareCenterPanel.Layout.Column = 2;
            app.CompareRightPanel = uipanel(app.CompareGrid,'Title','Comparison Outputs');
            app.CompareRightPanel.Layout.Column = 3;

            cgl = uigridlayout(app.CompareLeftPanel,[6 1]);
            cgl.RowHeight = {24,180,24,24,24,'1x'};
            uilabel(cgl,'Text','Edit the two scenarios below:');
            app.CompareConfigTable = uitable(cgl);
            app.CompareConfigTable.ColumnName = {'Case','Section','Material','Support','LoadType','LoadMag','Length','Dim1','Dim2'};
            app.CompareConfigTable.Data = {
                'A','Rectangle','Steel','Simply Supported','Point',2500,5,0.05,0.15;
                'B','I-Beam','Steel','Simply Supported','Point',2500,5,0.16,0.25};
            app.RunCompareButton = uibutton(cgl,'Text','RUN COMPARISON','ButtonPushedFcn',@(s,e)runComparison(app));
            uilabel(cgl,'Text','Dim1/Dim2 meaning depends on section. Rectangle: b,h. Circle: Do,0. I-beam: bf,total depth.');

            cg2 = uigridlayout(app.CompareCenterPanel,[1 1]);
            app.CompareAxes = uiaxes(cg2); title(app.CompareAxes,'Compare Max Stress and Deflection'); xlabel(app.CompareAxes,'Metric'); ylabel(app.CompareAxes,'Value');

            cg3 = uigridlayout(app.CompareRightPanel,[2 1]);
            app.CompareResultsTable = uitable(cg3);
            app.CompareResultsTable.ColumnName = {'Metric','Case A','Case B','Preferred'};
            app.CompareResultsTable.RowName = {};
            app.CompareTextArea = uitextarea(cg3,'Editable','off');

            %% Database tab
            app.DatabaseGrid = uigridlayout(app.DatabaseTab,[3 1]);
            app.DatabaseGrid.RowHeight = {120,'1x','1x'};
            app.DatabaseTextArea = uitextarea(app.DatabaseGrid,'Editable','off');
            app.DatabaseTextArea.Value = {...
                'Built-in standard section tables (demo-scale V2.3 database).', ...
                'These values are approximate and suitable for teaching, prototyping, and comparisons.', ...
                'When Section Mode = Standard Section Table, the solver reads A, I, S, and depth directly from the selected section.'};

            app.WShapeTable = uitable(app.DatabaseGrid);
            app.WShapeTable.ColumnName = {'W Shape','A (m^2)','I (m^4)','S (m^3)','Depth (m)','Weight (kg/m)'};
            app.WShapeTable.Data = [app.StandardSections.W.names(:), num2cell(app.StandardSections.W.A(:)), num2cell(app.StandardSections.W.I(:)), ...
                                    num2cell(app.StandardSections.W.S(:)), num2cell(app.StandardSections.W.depth(:)), num2cell(app.StandardSections.W.weight(:))];

            app.HSSTable = uitable(app.DatabaseGrid);
            app.HSSTable.ColumnName = {'HSS','A (m^2)','I (m^4)','S (m^3)','Depth (m)','Weight (kg/m)'};
            app.HSSTable.Data = [app.StandardSections.HSS.names(:), num2cell(app.StandardSections.HSS.A(:)), num2cell(app.StandardSections.HSS.I(:)), ...
                                 num2cell(app.StandardSections.HSS.S(:)), num2cell(app.StandardSections.HSS.depth(:)), num2cell(app.StandardSections.HSS.weight(:))];
        end

        function seedDefaultLoads(app)
            app.LoadTable.Data = {
                'Point', 2500, 2.5, 2.5;
                'UDL',   400,  0.0, 5.0;
                };
        end

        function resetAll(app)
            app.ScenarioDropDown.Value = 'Steel Rectangle Demo';
            applyScenarioPreset(app);
        end

        function applyScenarioPreset(app)
            preset = app.ScenarioDropDown.Value;
            switch preset
                case 'Custom'
                    % no overwrite
                case 'Steel Rectangle Demo'
                    app.SectionModeDropDown.Value = 'Custom Geometry';
                    app.SectionDropDown.Value = 'Rectangle';
                    app.MaterialDropDown.Value = 'Steel';
                    app.SupportDropDown.Value = 'Simply Supported';
                    app.LengthField.Value = 5;
                    app.WidthField.Value = 0.05;
                    app.HeightField.Value = 0.15;
                    app.LoadTable.Data = {'Point',2500,2.5,2.5};
                case 'Multi-Load Tube Demo'
                    app.SectionModeDropDown.Value = 'Custom Geometry';
                    app.SectionDropDown.Value = 'Rectangular Tube';
                    app.MaterialDropDown.Value = 'Steel';
                    app.SupportDropDown.Value = 'Simply Supported';
                    app.LengthField.Value = 6;
                    app.TubeBField.Value = 0.12;
                    app.TubeHField.Value = 0.20;
                    app.TubeTField.Value = 0.010;
                    app.LoadTable.Data = {
                        'Point',1800,1.5,1.5;
                        'Point',2200,4.5,4.5;
                        'UDL',350,2.0,5.5};
                case 'Cantilever Circle Demo'
                    app.SectionModeDropDown.Value = 'Custom Geometry';
                    app.SectionDropDown.Value = 'Solid Circle';
                    app.MaterialDropDown.Value = 'Aluminum';
                    app.SupportDropDown.Value = 'Cantilever';
                    app.LengthField.Value = 3;
                    app.OuterDField.Value = 0.075;
                    app.LoadTable.Data = {'Point',1200,3.0,3.0};
                case 'Standard W-Shape Demo'
                    app.SectionModeDropDown.Value = 'Standard Section Table';
                    app.StandardSectionDropDown.Value = 'W12x26';
                    app.MaterialDropDown.Value = 'Steel';
                    app.SupportDropDown.Value = 'Simply Supported';
                    app.LengthField.Value = 7;
                    app.LoadTable.Data = {
                        'Point', 9000, 3.5, 3.5;
                        'UDL',   1200, 0.0, 7.0};
            end
            applyMaterialPreset(app);
            updateGeometryUI(app);
            updateSelectedLoadDropdown(app);
            computeNow(app);
        end

        function onSectionModeChanged(app)
            updateGeometryUI(app);
            computeNow(app);
        end

        function onSectionChanged(app)
            updateGeometryUI(app);
            computeNow(app);
        end

        function onMaterialChanged(app)
            applyMaterialPreset(app);
            computeNow(app);
        end

        function applyMaterialPreset(app)
            switch app.MaterialDropDown.Value
                case 'Steel'
                    app.EField.Value = 200e9;
                    app.YieldField.Value = 250e6;
                    app.DensityField.Value = 7850;
                case 'Aluminum'
                    app.EField.Value = 69e9;
                    app.YieldField.Value = 150e6;
                    app.DensityField.Value = 2700;
                case 'Wood'
                    app.EField.Value = 11e9;
                    app.YieldField.Value = 40e6;
                    app.DensityField.Value = 650;
                case 'Custom'
            end
        end

        function updateGeometryUI(app)
            mode = app.SectionModeDropDown.Value;
            sec = app.SectionDropDown.Value;

            allFields = [app.WidthField,app.HeightField,app.OuterDField,app.InnerDField,app.TubeBField,app.TubeHField,app.TubeTField,...
                         app.ChannelBField,app.ChannelHField,app.ChannelTfField,app.ChannelTwField,...
                         app.FlangeWidthField,app.FlangeThicknessField,app.WebThicknessField,app.WebHeightField];
            for k=1:numel(allFields), allFields(k).Visible = 'off'; end

            labels = findall(app.LeftPanel,'Type','uilabel');
            for k=1:numel(labels)
                txt = labels(k).Text;
                if contains(txt,'Rectangle Width') || contains(txt,'Rectangle Height') || contains(txt,'Outer Diameter') || ...
                   contains(txt,'Inner Diameter') || contains(txt,'Tube Width') || contains(txt,'Tube Height') || contains(txt,'Tube Thickness') || ...
                   contains(txt,'Channel Width') || contains(txt,'Channel Height') || contains(txt,'Channel Flange') || contains(txt,'Channel Web') || ...
                   contains(txt,'I-Beam Flange Width') || contains(txt,'I-Beam Flange Thickness') || contains(txt,'I-Beam Web Thickness') || contains(txt,'I-Beam Web Height') || ...
                   strcmp(txt,'Custom Section') || strcmp(txt,'Standard Section')
                    labels(k).Visible = 'off';
                end
            end

            if strcmp(mode,'Custom Geometry')
                showLabel(app,'Custom Section',true);
                showLabel(app,'Standard Section',false);
                app.SectionDropDown.Visible = 'on';
                app.StandardSectionDropDown.Visible = 'off';

                switch sec
                    case 'Rectangle'
                        showPair(app, {'Rectangle Width b (m)','Rectangle Height h (m)'}, [app.WidthField, app.HeightField]);
                    case 'Solid Circle'
                        showPair(app, {'Outer Diameter Do (m)'}, app.OuterDField);
                    case 'Hollow Circle'
                        showPair(app, {'Outer Diameter Do (m)','Inner Diameter Di (m)'}, [app.OuterDField, app.InnerDField]);
                    case 'I-Beam'
                        showPair(app, {'I-Beam Flange Width bf (m)','I-Beam Flange Thickness tf (m)','I-Beam Web Thickness tw (m)','I-Beam Web Height hw (m)'}, ...
                            [app.FlangeWidthField,app.FlangeThicknessField,app.WebThicknessField,app.WebHeightField]);
                    case 'Rectangular Tube'
                        showPair(app, {'Tube Width b (m)','Tube Height h (m)','Tube Thickness t (m)'}, [app.TubeBField,app.TubeHField,app.TubeTField]);
                    case 'Channel'
                        showPair(app, {'Channel Width b (m)','Channel Height h (m)','Channel Flange tf (m)','Channel Web tw (m)'}, ...
                            [app.ChannelBField,app.ChannelHField,app.ChannelTfField,app.ChannelTwField]);
                end
            else
                showLabel(app,'Custom Section',false);
                showLabel(app,'Standard Section',true);
                app.SectionDropDown.Visible = 'off';
                app.StandardSectionDropDown.Visible = 'on';
            end
        end

        function addPointLoad(app)
            data = app.LoadTable.Data;
            L = app.LengthField.Value;
            data(end+1,:) = {'Point',1000,L/2,L/2};
            app.LoadTable.Data = data;
            updateSelectedLoadDropdown(app);
            computeNow(app);
        end

        function addUDL(app)
            data = app.LoadTable.Data;
            L = app.LengthField.Value;
            data(end+1,:) = {'UDL',200,0,L};
            app.LoadTable.Data = data;
            updateSelectedLoadDropdown(app);
            computeNow(app);
        end

        function deleteSelectedLoad(app)
            idx = parseLoadIndex(app.SelectedLoadDropDown.Value);
            data = app.LoadTable.Data;
            if isempty(data), return; end
            idx = min(max(idx,1),size(data,1));
            data(idx,:) = [];
            app.LoadTable.Data = data;
            updateSelectedLoadDropdown(app);
            computeNow(app);
        end

        function clearLoads(app)
            app.LoadTable.Data = cell(0,4);
            updateSelectedLoadDropdown(app);
            computeNow(app);
        end

        function onLoadTableEdited(app)
            updateSelectedLoadDropdown(app);
            computeNow(app);
        end

        function updateSelectedLoadDropdown(app)
            data = app.LoadTable.Data;
            if isempty(data)
                app.SelectedLoadDropDown.Items = {'No Loads'};
                app.SelectedLoadDropDown.Value = 'No Loads';
                app.LoadPositionSlider.Enable = 'off';
                app.LoadPositionLabel.Text = '-';
                return;
            end
            items = arrayfun(@(k)sprintf('Load %d',k),1:size(data,1),'UniformOutput',false);
            app.SelectedLoadDropDown.Items = items;
            if ~ismember(app.SelectedLoadDropDown.Value, items)
                app.SelectedLoadDropDown.Value = items{1};
            end
            app.LoadPositionSlider.Enable = 'on';
            syncSliderFromSelectedLoad(app);
        end

        function syncSliderFromSelectedLoad(app)
            data = app.LoadTable.Data;
            if isempty(data), return; end
            idx = parseLoadIndex(app.SelectedLoadDropDown.Value);
            idx = min(max(idx,1),size(data,1));
            x1 = cell2num(data{idx,3});
            L = app.LengthField.Value;
            app.LoadPositionSlider.Limits = [0 L];
            app.LoadPositionSlider.Value = min(max(x1,0),L);
            app.LoadPositionLabel.Text = sprintf('%.3f m', app.LoadPositionSlider.Value);
        end

        function moveSelectedLoad(app, xval)
            data = app.LoadTable.Data;
            if isempty(data), return; end
            idx = parseLoadIndex(app.SelectedLoadDropDown.Value);
            idx = min(max(idx,1),size(data,1));
            L = app.LengthField.Value;
            xval = min(max(xval,0),L);
            typ = string(data{idx,1});
            if strcmpi(typ,'Point')
                data{idx,3} = xval;
                data{idx,4} = xval;
            else
                x1 = cell2num(data{idx,3});
                x2 = cell2num(data{idx,4});
                span = max(x2-x1,0);
                newx1 = min(max(xval,0),max(L-span,0));
                data{idx,3} = newx1;
                data{idx,4} = newx1 + span;
            end
            app.LoadTable.Data = data;
            app.LoadPositionLabel.Text = sprintf('%.3f m', xval);
            computeNow(app);
        end

        function computeNow(app)
            L = app.LengthField.Value;
            E = app.EField.Value;
            Sy = app.YieldField.Value;
            rho = app.DensityField.Value;

            [A,I,S,c,sectionName,geomText,wtPerLength] = sectionProps(app);

            n = 800;
            x = linspace(0,L,n);
            dx = x(2)-x(1);
            q = zeros(size(x));     % downward load intensity N/m
            pointLoads = [];        % rows [P, a]

            data = app.LoadTable.Data;
            if ~isempty(data)
                for i = 1:size(data,1)
                    typ = string(data{i,1});
                    mag = cell2num(data{i,2});
                    x1 = cell2num(data{i,3});
                    x2 = cell2num(data{i,4});
                    x1 = min(max(x1,0),L);
                    x2 = min(max(x2,x1),L);

                    if strcmpi(typ,'Point')
                        pointLoads = [pointLoads; mag, x1]; %#ok<AGROW>
                    else
                        mask = x >= x1 & x <= x2;
                        q(mask) = q(mask) + mag;
                    end
                end
            end

            % reactions and internal actions
            support = app.SupportDropDown.Value;
            switch support
                case 'Simply Supported'
                    total_udl = trapz(x,q);
                    total_udl_moment = trapz(x,q.*x);

                    if isempty(pointLoads), total_point = 0; else, total_point = sum(pointLoads(:,1), 'omitnan'); end
                    if isempty(pointLoads), total_point_moment = 0; else, total_point_moment = sum(pointLoads(:,1).*pointLoads(:,2), 'omitnan'); end

                    RB = (total_udl_moment + total_point_moment)/max(L,eps);
                    RA = total_udl + total_point - RB;

                    V = RA - cumtrapz(x,q);
                    for k = 1:size(pointLoads,1)
                        V = V - pointLoads(k,1)*(x >= pointLoads(k,2));
                    end
                    M = cumtrapz(x,V);
                    % force M(L)=0 correction
                    M = M - (x/L)*M(end);

                    v = deflectionFromMomentSimplySupported(x,M,E,I);

                    R1 = RA; R2 = RB;
                    R1name = 'Left Reaction';
                    R2name = 'Right Reaction';
                    R2unit = 'N';

                case 'Cantilever'
                    total_udl = trapz(x,q);
                    total_udl_moment = trapz(x,q.*x);
                    if isempty(pointLoads), total_point = 0; else, total_point = sum(pointLoads(:,1), 'omitnan'); end
                    if isempty(pointLoads), total_point_moment = 0; else, total_point_moment = sum(pointLoads(:,1).*pointLoads(:,2), 'omitnan'); end

                    R1 = total_udl + total_point;
                    R2 = total_udl_moment + total_point_moment;
                    R1name = 'Fixed Shear';
                    R2name = 'Fixed Moment';
                    R2unit = 'N·m';

                    % Build from right to left
                    V = flip(cumtrapz(flip(x), flip(q)));
                    for k = 1:size(pointLoads,1)
                        V = V + pointLoads(k,1)*(x <= pointLoads(k,2));
                    end
                    M = flip(cumtrapz(flip(x), flip(V)));
                    v = deflectionFromMomentCantilever(x,M,E,I);
            end

            [Vmax, idxV] = max(abs(V)); xVmax = x(idxV);
            [Mmax, idxM] = max(abs(M)); xMmax = x(idxM);
            sigmaMax = Mmax/max(S,eps);
            [vmax, idxd] = max(abs(v)); xdmax = x(idxd);
            fos = Sy/max(sigmaMax,eps);

            % simple weight estimate
            totalMass = rho*A*L;
            totalWeight = totalMass*9.81;

            app.LastResults = struct(...
                'x',x,'q',q,'pointLoads',pointLoads,'V',V,'M',M,'v',v,'L',L,'E',E,'Sy',Sy,...
                'A',A,'I',I,'S',S,'c',c,'sectionName',sectionName,'geomText',geomText,'support',support,...
                'R1',R1,'R2',R2,'R1name',R1name,'R2name',R2name,'R2unit',R2unit,'Vmax',Vmax,'xVmax',xVmax,...
                'Mmax',Mmax,'xMmax',xMmax,'sigmaMax',sigmaMax,'vmax',vmax,'xdmax',xdmax,'fos',fos,...
                'wtPerLength',wtPerLength,'totalWeight',totalWeight);

            rows = {
                'Area', A, 'm^2', 'Cross-sectional area'
                'Inertia I', I, 'm^4', 'Second moment of area'
                'Section Modulus S', S, 'm^3', 'Bending section modulus'
                R1name, R1, 'N', 'Support reaction'
                R2name, R2, R2unit, 'Support reaction'
                'Max Shear', Vmax, 'N', sprintf('Occurs at x = %.4f m',xVmax)
                'Max Moment', Mmax, 'N·m', sprintf('Occurs at x = %.4f m',xMmax)
                'Max Stress', sigmaMax, 'Pa', 'sigma_max = M_max / S'
                'Max Deflection', vmax, 'm', sprintf('Occurs at x = %.4f m',xdmax)
                'Factor of Safety', fos, '-', 'FoS = Sy / sigma_max'
                'Weight per Length', wtPerLength*9.81, 'N/m', 'Self-weight estimate from rho*A'
                'Total Beam Weight', totalWeight, 'N', 'Estimated total self-weight'
                };

            out = cell(size(rows,1),4);
            for i = 1:size(rows,1)
                out{i,1} = rows{i,1};
                out{i,2} = formatValue(rows{i,2});
                out{i,3} = rows{i,3};
                out{i,4} = rows{i,4};
            end
            app.ResultsTable.Data = out;

            app.InterpretationArea.Value = {
                ['Section: ' sectionName]
                ['Geometry: ' geomText]
                ['Support: ' support]
                ['Loads active: ' num2str(size(data,1))]
                ' '
                sprintf('Maximum moment = %s N·m at x = %.4f m', formatValue(Mmax), xMmax)
                sprintf('Maximum stress = %s Pa = %s MPa', formatValue(sigmaMax), formatValue(sigmaMax/1e6))
                sprintf('Maximum deflection = %s m = %s mm', formatValue(vmax), formatValue(vmax*1000))
                sprintf('Factor of safety = %s', formatValue(fos))
                ' '
                interpretationSentence(fos, vmax, L)
                ' '
                'Teaching note: section depth typically has a strong effect on stiffness because I grows rapidly with height.'
                };

            if fos >= 2
                app.StatusLamp.Color = [0 0.75 0];
                app.StatusLabel.Text = 'STATUS: SAFE';
            elseif fos >= 1
                app.StatusLamp.Color = [0.95 0.75 0];
                app.StatusLabel.Text = 'STATUS: WARNING';
            else
                app.StatusLamp.Color = [0.85 0 0];
                app.StatusLabel.Text = 'STATUS: FAILURE';
            end

            drawSketch(app);
            drawShear(app);
            drawMoment(app);
            drawDeflection(app);
            drawStressDistribution(app);
        end

        function [A,I,S,c,sectionName,geomText,wtPerLength] = sectionProps(app)
            rho = app.DensityField.Value;
            mode = app.SectionModeDropDown.Value;

            if strcmp(mode,'Standard Section Table')
                name = app.StandardSectionDropDown.Value;
                idx = find(strcmp(app.StandardSections.W.names, name),1);
                if ~isempty(idx)
                    A = app.StandardSections.W.A(idx);
                    I = app.StandardSections.W.I(idx);
                    S = app.StandardSections.W.S(idx);
                    c = app.StandardSections.W.depth(idx)/2;
                    wtPerLength = app.StandardSections.W.weight(idx);
                    sectionName = ['Standard W Shape: ' name];
                    geomText = sprintf('Database section, depth = %.4f m', 2*c);
                    return;
                end
                idx = find(strcmp(app.StandardSections.HSS.names, name),1);
                A = app.StandardSections.HSS.A(idx);
                I = app.StandardSections.HSS.I(idx);
                S = app.StandardSections.HSS.S(idx);
                c = app.StandardSections.HSS.depth(idx)/2;
                wtPerLength = app.StandardSections.HSS.weight(idx);
                sectionName = ['Standard HSS: ' name];
                geomText = sprintf('Database section, depth = %.4f m', 2*c);
                return;
            end

            sec = app.SectionDropDown.Value;
            switch sec
                case 'Rectangle'
                    b = app.WidthField.Value; h = app.HeightField.Value;
                    A = b*h;
                    I = b*h^3/12;
                    c = h/2;
                    S = I/c;
                    sectionName = 'Rectangle';
                    geomText = sprintf('b = %.5f m, h = %.5f m',b,h);

                case 'Solid Circle'
                    d = app.OuterDField.Value;
                    A = pi*d^2/4;
                    I = pi*d^4/64;
                    c = d/2;
                    S = I/c;
                    sectionName = 'Solid Circle';
                    geomText = sprintf('d = %.5f m',d);

                case 'Hollow Circle'
                    Do = app.OuterDField.Value;
                    Di = min(app.InnerDField.Value,0.999*Do);
                    A = pi*(Do^2-Di^2)/4;
                    I = pi*(Do^4-Di^4)/64;
                    c = Do/2;
                    S = I/c;
                    sectionName = 'Hollow Circle';
                    geomText = sprintf('Do = %.5f m, Di = %.5f m',Do,Di);

                case 'Rectangular Tube'
                    b = app.TubeBField.Value; h = app.TubeHField.Value; t = min(app.TubeTField.Value,0.49*min(b,h));
                    bi = max(b-2*t,1e-6); hi = max(h-2*t,1e-6);
                    A = b*h - bi*hi;
                    I = b*h^3/12 - bi*hi^3/12;
                    c = h/2;
                    S = I/c;
                    sectionName = 'Rectangular Tube';
                    geomText = sprintf('b = %.5f m, h = %.5f m, t = %.5f m',b,h,t);

                case 'I-Beam'
                    bf = app.FlangeWidthField.Value; tf = app.FlangeThicknessField.Value; tw = app.WebThicknessField.Value; hw = app.WebHeightField.Value;
                    H = hw + 2*tf;
                    A = 2*bf*tf + tw*hw;
                    ybar = hw/2 + tf/2;
                    I = 2*(bf*tf^3/12 + bf*tf*ybar^2) + tw*hw^3/12;
                    c = H/2;
                    S = I/c;
                    sectionName = 'I-Beam';
                    geomText = sprintf('bf = %.5f m, tf = %.5f m, tw = %.5f m, hw = %.5f m',bf,tf,tw,hw);

                case 'Channel'
                    b = app.ChannelBField.Value; h = app.ChannelHField.Value; tf = app.ChannelTfField.Value; tw = app.ChannelTwField.Value;
                    % Strong-axis bending about horizontal centroidal axis
                    A = 2*b*tf + tw*(h-2*tf);
                    H = h;
                    ybar = h/2 - tf/2;
                    webh = h - 2*tf;
                    I = 2*(b*tf^3/12 + b*tf*ybar^2) + tw*webh^3/12;
                    c = H/2;
                    S = I/c;
                    sectionName = 'Channel';
                    geomText = sprintf('b = %.5f m, h = %.5f m, tf = %.5f m, tw = %.5f m',b,h,tf,tw);
            end
            wtPerLength = rho*A;
        end

        function drawSketch(app)
            ax = app.SketchAxes;
            cla(ax); hold(ax,'on');
            R = app.LastResults; L = R.L;
            plot(ax,[0 L],[0 0],'LineWidth',3);

            if strcmp(R.support,'Simply Supported')
                plot(ax,0,0,'v','MarkerSize',10,'LineWidth',1.5);
                plot(ax,L,0,'o','MarkerSize',7,'LineWidth',1.5);
            else
                plot(ax,[0 0],[-0.35 0.35],'LineWidth',4);
            end

            data = app.LoadTable.Data;
            ymax = 0.18;
            for i = 1:size(data,1)
                typ = string(data{i,1});
                mag = cell2num(data{i,2});
                x1 = cell2num(data{i,3});
                x2 = cell2num(data{i,4});
                if strcmpi(typ,'Point')
                    quiver(ax,x1,0,0,-0.22,0,'LineWidth',1.8,'MaxHeadSize',1.5);
                    text(ax,x1,0.06,sprintf('P%d=%s N',i,formatValue(mag)),'HorizontalAlignment','center');
                else
                    xs = linspace(x1,x2,7);
                    for k = 1:numel(xs)
                        quiver(ax,xs(k),ymax,0,-0.16,0,'LineWidth',1.2,'MaxHeadSize',1.5);
                    end
                    plot(ax,[x1 x2],[ymax ymax],'LineWidth',1.2);
                    text(ax,(x1+x2)/2,ymax+0.05,sprintf('w%d=%s N/m',i,formatValue(mag)),'HorizontalAlignment','center');
                end
            end
            title(ax,'Beam and Loads');
            xlabel(ax,'x (m)');
            ylabel(ax,'Sketch');
            ylim(ax,[-0.4 0.35]);
            xlim(ax,[-0.05*L 1.05*L]);
            grid(ax,'on');
            hold(ax,'off');
        end

        function drawShear(app)
            ax = app.ShearAxes;
            cla(ax);
            plot(ax,app.LastResults.x,app.LastResults.V,'LineWidth',1.7);
            hold(ax,'on'); yline(ax,0,'--'); grid(ax,'on'); hold(ax,'off');
            title(ax,'Shear Force Diagram');
        end

        function drawMoment(app)
            ax = app.MomentAxes;
            cla(ax);
            plot(ax,app.LastResults.x,app.LastResults.M,'LineWidth',1.7);
            hold(ax,'on'); yline(ax,0,'--'); grid(ax,'on'); hold(ax,'off');
            title(ax,'Bending Moment Diagram');
        end

        function drawDeflection(app)
            ax = app.DeflectionAxes;
            cla(ax);
            plot(ax,app.LastResults.x,app.LastResults.v,'LineWidth',1.7);
            hold(ax,'on'); yline(ax,0,'--'); grid(ax,'on'); hold(ax,'off');
            title(ax,'Deflection Curve');
        end

        function drawStressDistribution(app)
            ax = app.StressAxes;
            cla(ax); hold(ax,'on');
            [Y,Z,sigmaMap,outlineX,outlineY] = buildStressMap(app, app.LastResults.sigmaMax);
            if isempty(Y)
                text(ax,0.1,0.5,'Stress plot not available for this shape');
                hold(ax,'off');
                return;
            end
            imagesc(ax, Y(1,:), Z(:,1), sigmaMap);
            set(ax,'YDir','normal');
            plot(ax, outlineX, outlineY, 'k-','LineWidth',1.5);
            colorbar(ax);
            title(ax,'Stress Distribution at Max Moment');
            xlabel(ax,'Section width axis');
            ylabel(ax,'Section depth axis');
            axis(ax,'equal');
            grid(ax,'on');
            hold(ax,'off');
        end

        function runComparison(app)
            D = app.CompareConfigTable.Data;
            if isempty(D) || size(D,1) < 2
                return;
            end

            A = solveMiniCase(D(1,:));
            B = solveMiniCase(D(2,:));

            rows = {
                'Max Stress (Pa)', A.sigma, B.sigma, betterSmall(A.sigma,B.sigma)
                'Max Deflection (m)', A.defl, B.defl, betterSmall(A.defl,B.defl)
                'Factor of Safety (-)', A.fos, B.fos, betterLarge(A.fos,B.fos)
                'Weight / Length (N/m)', A.wt, B.wt, betterSmall(A.wt,B.wt)
                'Max Moment (N·m)', A.moment, B.moment, betterSmall(A.moment,B.moment)
                };
            out = cell(size(rows,1),4);
            for i=1:size(rows,1)
                out{i,1} = rows{i,1};
                out{i,2} = formatValue(rows{i,2});
                out{i,3} = formatValue(rows{i,3});
                out{i,4} = rows{i,4};
            end
            app.CompareResultsTable.Data = out;

            cla(app.CompareAxes);
            cats = categorical({'Stress (MPa)','Deflection (mm)','FoS'});
            valsA = [A.sigma/1e6, A.defl*1000, A.fos];
            valsB = [B.sigma/1e6, B.defl*1000, B.fos];
            bar(app.CompareAxes, cats, [valsA; valsB]');
            legend(app.CompareAxes, {'Case A','Case B'}, 'Location','best');
            title(app.CompareAxes,'Case A vs Case B');

            app.CompareTextArea.Value = {
                'Comparison summary:'
                ['Case A section = ' A.section]
                ['Case B section = ' B.section]
                ' '
                ['Preferred on stress: ' betterSmall(A.sigma,B.sigma)]
                ['Preferred on deflection: ' betterSmall(A.defl,B.defl)]
                ['Preferred on FoS: ' betterLarge(A.fos,B.fos)]
                ' '
                'Use this tab to show why deeper or more efficient sections outperform basic ones.'
                };

            function R = solveMiniCase(row)
                section = string(row{2});
                material = string(row{3});
                support = string(row{4});
                loadType = string(row{5});
                P = cell2num(row{6});
                L = cell2num(row{7});
                d1 = cell2num(row{8});
                d2 = cell2num(row{9});

                switch material
                    case "Steel", E=200e9; Sy=250e6; rho=7850;
                    case "Aluminum", E=69e9; Sy=150e6; rho=2700;
                    otherwise, E=11e9; Sy=40e6; rho=650;
                end

                switch section
                    case "Rectangle"
                        b=d1; h=max(d2,1e-4);
                        Asec=b*h; Isec=b*h^3/12; c=h/2; secname='Rectangle';
                    case "Solid Circle"
                        Do=d1;
                        Asec=pi*Do^2/4; Isec=pi*Do^4/64; c=Do/2; secname='Solid Circle';
                    case "I-Beam"
                        bf=d1; H=max(d2,1e-3); tf=0.05*H; tw=0.03*H; hw=H-2*tf;
                        Asec=2*bf*tf+tw*hw; ybar=hw/2+tf/2;
                        Isec=2*(bf*tf^3/12+bf*tf*ybar^2)+tw*hw^3/12; c=H/2; secname='I-Beam';
                    otherwise
                        b=d1; h=max(d2,1e-4); t=0.08*min(b,h);
                        Asec=b*h-(b-2*t)*(h-2*t); Isec=b*h^3/12-(b-2*t)*(h-2*t)^3/12; c=h/2; secname='Tube';
                end
                Ssec=Isec/c;

                if support=="Simply Supported"
                    if loadType=="Point"
                        Mmax = P*L/4; defl = P*L^3/(48*E*Isec);
                    else
                        Mmax = P*L^2/8; defl = 5*P*L^4/(384*E*Isec);
                    end
                else
                    if loadType=="Point"
                        Mmax = P*L; defl = P*L^3/(3*E*Isec);
                    else
                        Mmax = P*L^2/2; defl = P*L^4/(8*E*Isec);
                    end
                end

                sigma = Mmax/max(Ssec,eps);
                fos = Sy/max(sigma,eps);
                R = struct('sigma',sigma,'defl',defl,'fos',fos,'wt',rho*Asec*9.81,'moment',Mmax,'section',secname);
            end
        end
    end
end

%% ==== Helper functions ====

function v = deflectionFromMomentSimplySupported(x,M,E,I)
EI = E*I;
kappa = M/EI;
theta = cumtrapz(x,kappa);
vraw = cumtrapz(x,theta);
L = x(end);
v = vraw - (x/L)*vraw(end);
v = -v;
end

function v = deflectionFromMomentCantilever(x,M,E,I)
EI = E*I;
kappa = M/EI;
theta = cumtrapz(x,kappa);
v = cumtrapz(x,theta);
v = -v;
end

function idx = parseLoadIndex(txt)
tok = regexp(char(txt),'(\d+)','tokens','once');
if isempty(tok), idx = 1; else, idx = str2double(tok{1}); end
end

function v = cell2num(x)
if isnumeric(x), v = x; else, v = str2double(string(x)); end
if isnan(v), v = 0; end
end

function showPair(app, labelTexts, fields)
if ~iscell(labelTexts), labelTexts = {labelTexts}; end
labels = findall(app.LeftPanel,'Type','uilabel');
for k = 1:numel(labelTexts)
    for i = 1:numel(labels)
        if strcmp(labels(i).Text, labelTexts{k})
            labels(i).Visible = 'on';
        end
    end
end
for k = 1:numel(fields)
    fields(k).Visible = 'on';
end
end

function showLabel(app, txt, state)
labels = findall(app.LeftPanel,'Type','uilabel');
for i = 1:numel(labels)
    if strcmp(labels(i).Text, txt)
        labels(i).Visible = iff(state,'on','off');
    end
end
end

function s = formatValue(v)
if abs(v) >= 1e4 || (abs(v) > 0 && abs(v) < 1e-3)
    s = sprintf('%.6e',v);
else
    s = sprintf('%.6f',v);
end
end

function out = iff(cond,a,b)
if cond, out = a; else, out = b; end
end

function txt = interpretationSentence(fos, vmax, L)
if fos < 1
    txt = 'The beam exceeds the yield-based screening criterion. Reduce load, shorten span, or increase section modulus.';
elseif fos < 2
    txt = 'The beam has limited strength margin. This may be acceptable for exploration, but it is not conservative design.';
else
    if abs(vmax)/max(L,eps) > 1/180
        txt = 'Strength is acceptable, but deflection is relatively large for the span. Consider serviceability improvements.';
    else
        txt = 'Both strength and deflection appear reasonable for a screening-level check.';
    end
end
end

function pref = betterSmall(a,b)
if a < b, pref = 'Case A'; elseif b < a, pref = 'Case B'; else, pref = 'Tie'; end
end

function pref = betterLarge(a,b)
if a > b, pref = 'Case A'; elseif b > a, pref = 'Case B'; else, pref = 'Tie'; end
end

function [X,Y,S,outX,outY] = buildStressMap(app, sigmaMax)
% Returns a simple linear stress field by depth for each section.
mode = app.SectionModeDropDown.Value;
if strcmp(mode,'Standard Section Table')
    depth = 2*app.LastResults.c;
    width = depth/2;
    [X,Y] = meshgrid(linspace(-width/2,width/2,120), linspace(-depth/2,depth/2,140));
    S = sigmaMax * (Y/(depth/2));
    outX = [-width/2 width/2 width/2 -width/2 -width/2];
    outY = [-depth/2 -depth/2 depth/2 depth/2 -depth/2];
    return;
end

sec = app.SectionDropDown.Value;
switch sec
    case 'Rectangle'
        b = app.WidthField.Value; h = app.HeightField.Value;
        [X,Y] = meshgrid(linspace(-b/2,b/2,120), linspace(-h/2,h/2,140));
        S = sigmaMax * (Y/(h/2));
        outX = [-b/2 b/2 b/2 -b/2 -b/2]; outY = [-h/2 -h/2 h/2 h/2 -h/2];

    case 'Solid Circle'
        d = app.OuterDField.Value;
        [X,Y] = meshgrid(linspace(-d/2,d/2,140), linspace(-d/2,d/2,140));
        mask = X.^2 + Y.^2 <= (d/2)^2;
        S = sigmaMax * (Y/(d/2));
        S(~mask) = NaN;
        t = linspace(0,2*pi,240);
        outX = (d/2)*cos(t); outY = (d/2)*sin(t);

    case 'Hollow Circle'
        Do = app.OuterDField.Value; Di = min(app.InnerDField.Value,0.999*Do);
        [X,Y] = meshgrid(linspace(-Do/2,Do/2,160), linspace(-Do/2,Do/2,160));
        r2 = X.^2 + Y.^2;
        mask = r2 <= (Do/2)^2 & r2 >= (Di/2)^2;
        S = sigmaMax * (Y/(Do/2));
        S(~mask) = NaN;
        t = linspace(0,2*pi,240);
        outX = (Do/2)*cos(t); outY = (Do/2)*sin(t);

    case 'Rectangular Tube'
        b = app.TubeBField.Value; h = app.TubeHField.Value; t = min(app.TubeTField.Value,0.49*min(b,h));
        [X,Y] = meshgrid(linspace(-b/2,b/2,120), linspace(-h/2,h/2,140));
        mask = abs(X)<=b/2 & abs(Y)<=h/2 & ~(abs(X)<(b/2-t) & abs(Y)<(h/2-t));
        S = sigmaMax * (Y/(h/2));
        S(~mask) = NaN;
        outX = [-b/2 b/2 b/2 -b/2 -b/2]; outY = [-h/2 -h/2 h/2 h/2 -h/2];

    case 'I-Beam'
        bf = app.FlangeWidthField.Value; tf = app.FlangeThicknessField.Value; tw = app.WebThicknessField.Value; hw = app.WebHeightField.Value;
        H = hw + 2*tf;
        [X,Y] = meshgrid(linspace(-bf/2,bf/2,160), linspace(-H/2,H/2,180));
        flangeTop = abs(Y) >= hw/2 & abs(Y) <= H/2 & abs(X) <= bf/2;
        web = abs(Y) < hw/2 & abs(X) <= tw/2;
        mask = flangeTop | web;
        S = sigmaMax * (Y/(H/2));
        S(~mask) = NaN;
        outX = [-bf/2 bf/2 bf/2 tw/2 tw/2 bf/2 bf/2 -bf/2 -bf/2 -tw/2 -tw/2 -bf/2 -bf/2];
        outY = [H/2 H/2 hw/2 hw/2 -hw/2 -hw/2 -H/2 -H/2 -hw/2 -hw/2 hw/2 hw/2 H/2];

    case 'Channel'
        b = app.ChannelBField.Value; h = app.ChannelHField.Value; tf = app.ChannelTfField.Value; tw = app.ChannelTwField.Value;
        [X,Y] = meshgrid(linspace(-b/2,b/2,150), linspace(-h/2,h/2,180));
        flanges = abs(Y)>=h/2-tf & abs(X)<=b/2;
        web = abs(X)<=tw/2 & abs(Y)<h/2-tf;
        mask = flanges | web;
        S = sigmaMax * (Y/(h/2));
        S(~mask) = NaN;
        outX = [-b/2 b/2 b/2 tw/2 tw/2 b/2 b/2 -b/2 -b/2 -tw/2 -tw/2 -b/2 -b/2];
        outY = [h/2 h/2 h/2-tf h/2-tf -(h/2-tf) -(h/2-tf) -h/2 -h/2 -(h/2-tf) -(h/2-tf) h/2-tf h/2-tf h/2];

    otherwise
        X=[];Y=[];S=[];outX=[];outY=[];
end
end
