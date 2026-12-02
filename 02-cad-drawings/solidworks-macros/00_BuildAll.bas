Attribute VB_Name = "Mod_BuildAll"
' ===================================================================
'  BUILD ALL MCT PARTS (13 part files)
'  SolidWorks VBA macro - builds a native .SLDPRT with a named feature tree
'  Author: Ibrahim Mohamed Ibrahim Aly Noor
'  HOW TO RUN: Tools > Macro > New... (save e.g. as Mod_BuildAll.swp), in the VBA editor
'  delete the empty module, File > Import File... choose this .bas, then press F5 on "main".
'  The part is saved next to the macro (.swp) file.
' ===================================================================

' ===================================================================
'  Helper library - builds parts through the SolidWorks API (mm input)
' ===================================================================
Dim swApp As Object
Dim Part As Object
Dim SM As Object
Dim FM As Object
Dim gx() As Double
Dim gy() As Double
Dim gn As Long
Const MM As Double = 0.001
Const PI As Double = 3.14159265358979

Sub NewPart()
    Dim tpl As String
    tpl = swApp.GetUserPreferenceStringValue(8)            ' default part template
    If tpl = "" Then Err.Raise vbObjectError + 1, , "No default Part template. Set it in Tools > Options > Default Templates."
    Set Part = swApp.NewDocument(tpl, 0, 0, 0)
    If Part Is Nothing Then Err.Raise vbObjectError + 2, , "Could not create a new part."
    Set SM = Part.SketchManager
    Set FM = Part.FeatureManager
    SM.AddToDB = True
    SM.DisplayWhenAdded = False
End Sub

Function PlaneN(ByVal n As Long) As Object
    ' 1 = Front, 2 = Top, 3 = Right (works in any SolidWorks language)
    Dim f As Object, k As Long
    Set f = Part.FirstFeature
    Do While Not f Is Nothing
        If f.GetTypeName2 = "RefPlane" Then
            k = k + 1
            If k = n Then
                Set PlaneN = f
                Exit Function
            End If
        End If
        Set f = f.GetNextFeature
    Loop
End Function

Sub Sk(ByVal n As Long)
    Part.ClearSelection2 True
    PlaneN(n).Select2 False, 0
    SM.InsertSketch True
End Sub

Sub Ln(ByVal x1 As Double, ByVal y1 As Double, ByVal x2 As Double, ByVal y2 As Double)
    SM.CreateLine x1 * MM, y1 * MM, 0, x2 * MM, y2 * MM, 0
End Sub

Sub CLn(ByVal x1 As Double, ByVal y1 As Double, ByVal x2 As Double, ByVal y2 As Double)
    SM.CreateCenterLine x1 * MM, y1 * MM, 0, x2 * MM, y2 * MM, 0
End Sub

Sub Ci(ByVal x As Double, ByVal y As Double, ByVal r As Double)
    SM.CreateCircleByRadius x * MM, y * MM, 0, r * MM
End Sub

Sub Ar(ByVal xc As Double, ByVal yc As Double, ByVal x1 As Double, ByVal y1 As Double, _
       ByVal x2 As Double, ByVal y2 As Double, ByVal dirn As Integer)
    ' dirn = 1 counter-clockwise, -1 clockwise (from point 1 to point 2)
    SM.CreateArc xc * MM, yc * MM, 0, x1 * MM, y1 * MM, 0, x2 * MM, y2 * MM, 0, dirn
End Sub

Sub Rc(ByVal x1 As Double, ByVal y1 As Double, ByVal x2 As Double, ByVal y2 As Double)
    Ln x1, y1, x2, y1
    Ln x2, y1, x2, y2
    Ln x2, y2, x1, y2
    Ln x1, y2, x1, y1
End Sub

Sub Poly(ByVal s As String)
    ' closed polygon from "x,y;x,y;..."
    Dim p() As String, a() As String, b() As String, i As Long, n As Long
    p = Split(s, ";")
    n = UBound(p) + 1
    For i = 0 To n - 1
        a = Split(p(i), ",")
        b = Split(p((i + 1) Mod n), ",")
        Ln Val(a(0)), Val(a(1)), Val(b(0)), Val(b(1))
    Next i
End Sub

Sub Slot(ByVal x1 As Double, ByVal y1 As Double, ByVal x2 As Double, ByVal y2 As Double, ByVal r As Double)
    Dim d As Double, nx As Double, ny As Double
    d = Sqr((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
    nx = -(y2 - y1) / d
    ny = (x2 - x1) / d
    Ln x1 + nx * r, y1 + ny * r, x2 + nx * r, y2 + ny * r
    Ln x1 - nx * r, y1 - ny * r, x2 - nx * r, y2 - ny * r
    Ar x2, y2, x2 - nx * r, y2 - ny * r, x2 + nx * r, y2 + ny * r, 1
    Ar x1, y1, x1 + nx * r, y1 + ny * r, x1 - nx * r, y1 - ny * r, 1
End Sub

' ---------- involute gear profile ----------
Function InvF(ByVal a As Double) As Double
    InvF = Tan(a) - a
End Function

Function AcosF(ByVal x As Double) As Double
    If x >= 1 Then
        AcosF = 0
    Else
        AcosF = Atn(Sqr(1 - x * x) / x)
    End If
End Function

Function FA(ByVal r As Double, ByVal rb As Double, ByVal pa As Double, ByVal half As Double) As Double
    If r < rb Then r = rb
    FA = half + InvF(pa) - InvF(AcosF(rb / r))
End Function

Sub GP(ByVal r As Double, ByVal a As Double)
    gn = gn + 1
    ReDim Preserve gx(1 To gn)
    ReDim Preserve gy(1 To gn)
    gx(gn) = r * Cos(a)
    gy(gn) = r * Sin(a)
End Sub

Sub Gear(ByVal m As Double, ByVal z As Long, ByVal addf As Double, ByVal dedf As Double, ByVal rot As Double)
    ' External gear outline (addf=1, dedf=1.25) or internal-gear tooth spaces (addf=1.25, dedf=1)
    Const NF As Long = 8
    Dim pa As Double, rp As Double, rb As Double, ra As Double, rf As Double, half As Double
    Dim rs As Double, th As Double, r As Double, ta As Double, a0 As Double, a1 As Double
    Dim k As Long, i As Long, j As Long
    pa = 20# * PI / 180#
    rp = m * z / 2#: rb = rp * Cos(pa): ra = rp + addf * m: rf = rp - dedf * m
    half = PI / (2# * z)
    If rf < rb Then rs = rb Else rs = rf
    gn = 0
    For k = 0 To z - 1
        th = rot + 2# * PI * k / z
        If rf < rb Then GP rf, th - FA(rb, rb, pa, half)
        For i = 0 To NF
            r = rs + (ra - rs) * i / NF
            GP r, th - FA(r, rb, pa, half)
        Next i
        ta = FA(ra, rb, pa, half)
        For i = 1 To 3
            GP ra, th - ta + 2# * ta * i / 4#
        Next i
        For i = NF To 0 Step -1
            r = rs + (ra - rs) * i / NF
            GP r, th + FA(r, rb, pa, half)
        Next i
        If rf < rb Then GP rf, th + FA(rb, rb, pa, half)
        a0 = th + FA(rs, rb, pa, half)
        a1 = th + 2# * PI / z - FA(rs, rb, pa, half)
        For i = 1 To 3
            GP rf, a0 + (a1 - a0) * i / 4#
        Next i
    Next k
    For i = 1 To gn
        j = (i Mod gn) + 1
        SM.CreateLine gx(i) * MM, gy(i) * MM, 0, gx(j) * MM, gy(j) * MM, 0
    Next i
End Sub

' ---------- features ----------
Sub CloseSk()
    SM.InsertSketch True
    Part.ClearSelection2 True
    Part.FeatureByPositionReverse(0).Select2 False, 0
End Sub

Sub Named(f As Object, ByVal nm As String)
    If f Is Nothing Then Err.Raise vbObjectError + 10, , "Feature failed: " & nm
    f.Name = nm
    Part.ClearSelection2 True
End Sub

Sub Ext(ByVal d As Double, ByVal off As Double, ByVal flipOff As Boolean, ByVal rev As Boolean, ByVal nm As String)
    ' blind boss-extrude, optional start offset from the sketch plane
    Dim f As Object, t0 As Long
    CloseSk
    If off <> 0 Then t0 = 3 Else t0 = 0
    Set f = FM.FeatureExtrusion2(True, False, rev, 0, 0, d * MM, 0, False, False, False, False, 0, 0, _
                                 False, False, False, False, True, True, True, t0, off * MM, flipOff)
    Named f, nm
End Sub

Sub ExtMid(ByVal d As Double, ByVal off As Double, ByVal flipOff As Boolean, ByVal nm As String)
    ' mid-plane boss-extrude (symmetric about sketch plane or start offset)
    Dim f As Object, t0 As Long
    CloseSk
    If off <> 0 Then t0 = 3 Else t0 = 0
    Set f = FM.FeatureExtrusion2(True, False, False, 6, 0, d * MM, 0, False, False, False, False, 0, 0, _
                                 False, False, False, False, True, True, True, t0, off * MM, flipOff)
    Named f, nm
End Sub

Sub CutAll(ByVal nm As String)
    ' extruded cut, through all in both directions
    Dim f As Object
    CloseSk
    Set f = FM.FeatureCut4(False, False, False, 1, 1, 0.01, 0.01, False, False, False, False, 0, 0, _
                           False, False, False, False, False, True, True, True, True, False, 0, 0, False, False)
    Named f, nm
End Sub

Sub CutThru1(ByVal rev As Boolean, ByVal nm As String)
    ' extruded cut, through all in one direction (along plane normal unless rev)
    Dim f As Object
    CloseSk
    Set f = FM.FeatureCut4(True, False, rev, 1, 0, 0.01, 0, False, False, False, False, 0, 0, _
                           False, False, False, False, False, True, True, True, True, False, 0, 0, False, False)
    Named f, nm
End Sub

Sub CutMid(ByVal d As Double, ByVal off As Double, ByVal flipOff As Boolean, ByVal nm As String)
    ' mid-plane cut of depth d centred at start offset off
    Dim f As Object, t0 As Long
    CloseSk
    If off <> 0 Then t0 = 3 Else t0 = 0
    Set f = FM.FeatureCut4(True, False, False, 6, 0, d * MM, 0, False, False, False, False, 0, 0, _
                           False, False, False, False, False, True, True, True, True, False, t0, off * MM, flipOff, False)
    Named f, nm
End Sub

Sub Rev(ByVal nm As String)
    ' 360 deg revolve about the single centerline in the sketch
    Dim f As Object
    CloseSk
    Set f = FM.FeatureRevolve2(True, True, False, False, False, False, 0, 0, 2 * PI, 0, False, False, 0, 0, _
                               0, 0, 0, True, True, True)
    Named f, nm
End Sub

Sub Props(ByVal pn As String, ByVal desc As String, ByVal mat As String, ByVal swMat As String)
    Dim cpm As Object
    Set cpm = Part.Extension.CustomPropertyManager("")
    cpm.Add3 "PartNo", 30, pn, 2
    cpm.Add3 "Description", 30, desc, 2
    cpm.Add3 "Material", 30, mat, 2
    cpm.Add3 "Author", 30, "Ibrahim Mohamed Ibrahim Aly Noor", 2
    If swMat <> "" Then
        Part.SetMaterialPropertyName2 Part.ConfigurationManager.ActiveConfiguration.Name, "SOLIDWORKS Materials", swMat
    End If
End Sub

Sub SaveP(ByVal fname As String)
    Part.EditRebuild3
    Part.ShowNamedView2 "*Isometric", 7
    Part.ViewZoomtofit2
    Part.SaveAs3 swApp.GetCurrentMacroPathFolder & "\" & fname & ".SLDPRT", 0, 1
End Sub

Sub Build_MCT01()

    NewPart
    Sk 1
    Poly "0,0;40,0;40,4;4,4;4,54;0,54"
    ExtMid 50, 0, False, "L-Profile"
    Sk 1
    Poly "4,4;34,4;4,34"
    Ext 4, 21, False, False, "Gusset-1"
    Sk 1
    Poly "4,4;34,4;4,34"
    Ext 4, 21, True, True, "Gusset-2"
    Sk 3
    Ci 0, 29, 11.25
    CutAll "Pilot-Bore-22.5"
    Sk 3
    Ci -15.5, 13.5, 1.7
    Ci -15.5, 44.5, 1.7
    Ci 15.5, 13.5, 1.7
    Ci 15.5, 44.5, 1.7
    CutAll "Motor-Holes-4xD3.4"
    Sk 3
    Ar 20, 49, 25, 49, 20, 54, 1
    Ln 20, 54, 25, 54
    Ln 25, 54, 25, 49
    Ar -20, 49, -20, 54, -25, 49, 1
    Ln -25, 49, -25, 54
    Ln -25, 54, -20, 54
    CutAll "Corner-R5"
    Sk 2
    Slot 18, 12.5, 30, 12.5, 3.25
    Slot 18, -12.5, 30, -12.5, 3.25
    CutAll "Base-Slots"
    Props "MCT-01", "NEMA 17 Stepper Mount Bracket", "AL 6061-T6", "6061-T6 (SS)"
    SaveP "MCT-01_NEMA17_Bracket"
End Sub

Sub Build_MCT02()

    NewPart
    Sk 1
    Gear 2, 30, 1, 1.25, PI / 2
    Ext 20, 0, False, False, "Gear-Body-z30"
    Sk 1
    Ci 0, 0, 15
    Ext 10, 20, False, False, "Hub"
    Sk 1
    Ar 0, 0, 2, 5.6569, -2, 5.6569, -1
    Ln 2, 5.6569, 2, 7.8
    Ln 2, 7.8, -2, 7.8
    Ln -2, 7.8, -2, 5.6569
    CutAll "Bore-12-Keyway-4"
    Sk 1
    Ci 20, 0, 5
    Ci 0, 20, 5
    Ci -20, 0, 5
    Ci 0, -20, 5
    CutAll "Lightening-Holes"
    Props "MCT-02", "Involute Spur Gear m2 z30", "C45", "AISI 1045 Steel, cold drawn"
    SaveP "MCT-02_Spur_Gear_m2_z30"
End Sub

Sub Build_MCT03()

    NewPart
    Sk 1
    Poly "0,2.5;16,2.5;16,7.5;15.5,8;9,8;9,9;8,9;8,6.11;1,6.11;1,9;0,9"
    CLn 0, 0, 16, 0
    Rev "Pulley-Body"
    Sk 3
    Ci 0, 5.915, 0.555
    Ci -1.8278, 5.6255, 0.555
    Ci -3.4767, 4.7853, 0.555
    Ci -4.7853, 3.4767, 0.555
    Ci -5.6255, 1.8278, 0.555
    Ci -5.915, 0, 0.555
    Ci -5.6255, -1.8278, 0.555
    Ci -4.7853, -3.4767, 0.555
    Ci -3.4767, -4.7853, 0.555
    Ci -1.8278, -5.6255, 0.555
    Ci 0, -5.915, 0.555
    Ci 1.8278, -5.6255, 0.555
    Ci 3.4767, -4.7853, 0.555
    Ci 4.7853, -3.4767, 0.555
    Ci 5.6255, -1.8278, 0.555
    Ci 5.915, 0, 0.555
    Ci 5.6255, 1.8278, 0.555
    Ci 4.7853, 3.4767, 0.555
    Ci 3.4767, 4.7853, 0.555
    Ci 1.8278, 5.6255, 0.555
    CutMid 7, 4.5, False, "GT2-Teeth-x20"
    Sk 2
    Ci 12.5, 0, 1.25
    CutThru1 False, "SetScrew-M3-1"
    Sk 1
    Ci 12.5, 0, 1.25
    CutThru1 False, "SetScrew-M3-2"
    Props "MCT-03", "GT2 Timing Pulley 20T Bore 5", "AL 6061-T6", "6061-T6 (SS)"
    SaveP "MCT-03_GT2_Pulley_20T"
End Sub

Sub Build_MCT04A()

    NewPart
    Sk 1
    Ci 0, 0, 12.5
    Ext 14, 0, False, False, "Hub-Body"
    Sk 1
    Ci 0, 0, 4
    CutAll "Bore-8"
    Sk 1
    Rc -4, -13, 4, 13
    CutMid 4, 12, False, "Drive-Slot-8"
    Sk 2
    Ci 0, -7, 1.65
    CutThru1 False, "SetScrew-M4"
    Props "MCT-04-1", "Oldham Coupling Hub (2 off)", "AL 6061-T6", "6061-T6 (SS)"
    SaveP "MCT-04-1_Oldham_Hub"
End Sub

Sub Build_MCT04B()

    NewPart
    Sk 1
    Ci 0, 0, 12.5
    ExtMid 4, 0, False, "Disc"
    Sk 1
    Ln 3.9, -11.876, 3.9, 11.876
    Ar 0, 0, 3.9, 11.876, -3.9, 11.876, 1
    Ln -3.9, 11.876, -3.9, -11.876
    Ar 0, 0, -3.9, -11.876, 3.9, -11.876, 1
    ExtMid 3.8, 3.9, False, "Tongue-A"
    Sk 1
    Ln -11.876, 3.9, 11.876, 3.9
    Ar 0, 0, 11.876, 3.9, 11.876, -3.9, -1
    Ln 11.876, -3.9, -11.876, -3.9
    Ar 0, 0, -11.876, -3.9, -11.876, 3.9, -1
    ExtMid 3.8, 3.9, True, "Tongue-B"
    Props "MCT-04-2", "Oldham Coupling Centre Disc", "POM-C (Acetal)", ""
    SaveP "MCT-04-2_Oldham_Disc"
End Sub

Sub Build_MCT05()

    NewPart
    Sk 1
    Ln 1, 19.975, 120.7, 13.9825
    Ar 120, 0, 120.7, 13.9825, 120.7, -13.9825, -1
    Ln 120.7, -13.9825, 1, -19.975
    Ar 0, 0, 1, -19.975, 1, 19.975, -1
    Ext 8, 0, False, False, "Web"
    Sk 1
    Ci 0, 0, 20
    Ci 120, 0, 14
    Ext 12, 0, False, False, "Bosses"
    Sk 1
    Ci 0, 0, 11
    CutMid 14, 12, False, "Bearing-Seat-22H7"
    Sk 1
    Ci 0, 0, 9
    CutAll "Shoulder-Bore-18"
    Sk 1
    Ci 120, 0, 4
    CutAll "Elbow-Bore-8H7"
    Sk 1
    Ci 10.6066, 10.6066, 1.25
    Ci -10.6066, 10.6066, 1.25
    Ci -10.6066, -10.6066, 1.25
    Ci 10.6066, -10.6066, 1.25
    Ci 120, 9, 1.25
    Ci 120, -9, 1.25
    CutAll "M3-Tap-Holes"
    Sk 1
    Slot 40, 0, 80, 0, 6
    CutAll "Lightening-Slot"
    Props "MCT-05", "2-DOF Robot Arm Link 1", "AL 7075-T6", "7075-T6 (SN)"
    SaveP "MCT-05_Arm_Link_1"
End Sub

Sub Build_MCT06()

    NewPart
    Sk 1
    Poly "-17,0;17,0;17,21;16,22;-16,22;-17,21"
    ExtMid 30, 0, False, "Block"
    Sk 1
    Ci 0, 11, 7.5
    CutAll "Bearing-Bore-15H7"
    Sk 1
    Ci 0, 11, 7.9
    CutMid 1.1, 12.5, False, "Circlip-Groove-1"
    Sk 1
    Ci 0, 11, 7.9
    CutMid 1.1, 12.5, True, "Circlip-Groove-2"
    Sk 2
    Ci -12, -9, 1.65
    Ci -12, 9, 1.65
    Ci 12, -9, 1.65
    Ci 12, 9, 1.65
    CutAll "M4-Tap-Holes"
    Sk 2
    Ci 0, 0, 1.5
    CutMid 3.5, 20.25, False, "Lube-Hole"
    Props "MCT-06", "Linear Bearing Block SC8UU", "AL 6061-T6", "6061-T6 (SS)"
    SaveP "MCT-06_SC8UU_Bearing_Block"
End Sub

Sub Build_MCT07()

    NewPart
    Sk 1
    Ln 10, 0, 60, 0
    Ln 60, 0, 60, 18
    Ln 60, 18, 130, 18
    Ln 130, 18, 130, 0
    Ln 130, 0, 190, 0
    Ar 190, 10, 190, 0, 200, 10, 1
    Ln 200, 10, 200, 140
    Ar 190, 140, 200, 140, 190, 150, 1
    Ln 190, 150, 130, 150
    Ln 130, 150, 130, 132
    Ln 130, 132, 60, 132
    Ln 60, 132, 60, 150
    Ln 60, 150, 10, 150
    Ar 10, 140, 10, 150, 0, 140, 1
    Ln 0, 140, 0, 10
    Ar 10, 10, 0, 10, 10, 0, 1
    Ext 3, 0, False, False, "Plate-3mm"
    Sk 1
    Ci 38.97, 47.54, 1.6
    Ci 40.24, 95.8, 1.6
    Ci 91.04, 52.62, 1.6
    Ci 91.04, 80.56, 1.6
    CutAll "A-Arduino-Holes"
    Sk 1
    Ci 80, 28, 1.6
    Ci 110, 28, 1.6
    Ci 80, 122, 1.6
    Ci 110, 122, 1.6
    CutAll "B-Motor-Holes"
    Sk 1
    Ci 160, 60, 2.1
    Ci 190, 60, 2.1
    Ci 190, 90, 2.1
    Ci 160, 90, 2.1
    CutAll "C-Caster-Holes"
    Sk 1
    Ci 194, 30, 1.6
    Ci 194, 120, 1.6
    CutAll "D-Sensor-Holes"
    Sk 1
    Ci 112, 75, 6
    CutAll "E-Wire-Pass"
    Sk 1
    Slot 88, 38, 102, 38, 2.5
    Slot 88, 112, 102, 112, 2.5
    CutAll "Cable-Slots"
    Sk 1
    Slot 137, 30, 153, 30, 2
    Slot 137, 120, 153, 120, 2
    CutAll "Battery-Strap-Slots"
    Sk 1
    Rc 7.6, 65.1, 20.4, 84.9
    CutAll "Switch-Cutout"
    Props "MCT-07", "Differential-Drive Robot Chassis", "AL 5052-H32 t3", "5052-H32"
    SaveP "MCT-07_Robot_Chassis"
End Sub

Sub Build_MCT08()

    NewPart
    Sk 1
    Poly "-20,0;20,0;20,28;18,30;-18,30;-20,28"
    Ext 20, 0, False, False, "Block"
    Sk 1
    Ci 0, 15, 11.25
    CutMid 4, 0, False, "Nut-Counterbore-22.5"
    Sk 1
    Ci 0, 15, 5.1
    CutAll "Nut-Bore-10.2"
    Sk 1
    Ci -5.6569, 9.3431, 1.25
    Ci -5.6569, 20.6569, 1.25
    Ci 5.6569, 9.3431, 1.25
    Ci 5.6569, 20.6569, 1.25
    CutMid 8, 6, False, "M3-Tap-Holes-PCD16"
    Sk 2
    Ci -14, -10, 1.65
    Ci 14, -10, 1.65
    CutMid 16, 30, False, "M4-Tap-Holes-Top"
    Props "MCT-08", "T8 Lead-Screw Nut Carrier", "AL 6082-T6", "6061-T6 (SS)"
    SaveP "MCT-08_T8_Nut_Carrier"
End Sub

Sub Build_MCT09()

    NewPart
    Sk 1
    Ln 0, 30, 2, 30
    Ln 2, 30, 2, 4
    Ar 4, 4, 2, 4, 4, 2, 1
    Ln 4, 2, 25, 2
    Ln 25, 2, 25, 0
    Ln 25, 0, 4, 0
    Ar 4, 4, 4, 0, 0, 4, -1
    Ln 0, 4, 0, 30
    ExtMid 50, 0, False, "Bent-Body-t2-R2"
    Sk 3
    Ci -13, 18, 8.25
    Ci 13, 18, 8.25
    Ci -21, 9.5, 1.1
    Ci -21, 26.5, 1.1
    Ci 21, 9.5, 1.1
    Ci 21, 26.5, 1.1
    CutAll "Sensor-Holes"
    Sk 2
    Ci 15, 0, 3
    Ci 22, 0, 1
    Ci 8, 0, 1
    Ci 15, 7, 1
    Ci 15, -7, 1
    Slot 12, 18, 18, 18, 1.7
    Slot 12, -18, 18, -18, 1.7
    CutAll "Servo-Horn-Mount"
    Props "MCT-09", "HC-SR04 Ultrasonic Sensor Bracket", "AL 5052-H32 t2", "5052-H32"
    SaveP "MCT-09_Ultrasonic_Bracket"
End Sub

Sub Build_MCT10A()

    NewPart
    Sk 1
    Gear 1.25, 18, 1, 1.25, 0
    Ext 8, 0, False, False, "Sun-Gear-z18"
    Sk 1
    Ar 0, 0, 1.5, 2, -1.5, 2, -1
    Ln -1.5, 2, 1.5, 2
    CutAll "D-Bore-5"
    Props "MCT-10-1", "Planetary Sun Gear m1.25 z18", "C45 hardened", "AISI 1045 Steel, cold drawn"
    SaveP "MCT-10-1_Sun_Gear_z18"
End Sub

Sub Build_MCT10B()

    NewPart
    Sk 1
    Gear 1.25, 18, 1, 1.25, 0
    Ext 8, 0, False, False, "Planet-Gear-z18"
    Sk 1
    Ci 0, 0, 4
    CutAll "Bearing-Bore-8"
    Props "MCT-10-2", "Planetary Planet Gear m1.25 z18 (3 off)", "POM-C", ""
    SaveP "MCT-10-2_Planet_Gear_z18"
End Sub

Sub Build_MCT10C()

    NewPart
    Sk 1
    Ci 0, 0, 44
    Gear 1.25, 54, 1.25, 1, 0
    Ext 10, 0, False, False, "Ring-Gear-z54"
    Sk 1
    Ci 35.507, 20.5, 1.7
    Ci 0, 41, 1.7
    Ci -35.507, 20.5, 1.7
    Ci -35.507, -20.5, 1.7
    Ci 0, -41, 1.7
    Ci 35.507, -20.5, 1.7
    CutAll "Housing-Holes-6xD3.4"
    Props "MCT-10-3", "Planetary Ring Gear Housing m1.25 z54", "PA66-GF30", ""
    SaveP "MCT-10-3_Ring_Gear_Housing_z54"
End Sub

Sub main()
    Dim msg As String
    Set swApp = Application.SldWorks
    On Error Resume Next
    Err.Clear
    Build_MCT01
    If Err.Number <> 0 Then
        msg = msg & "FAILED MCT-01_NEMA17_Bracket: " & Err.Description & vbCrLf
    Else
        msg = msg & "OK     MCT-01_NEMA17_Bracket" & vbCrLf
    End If
    Err.Clear
    Build_MCT02
    If Err.Number <> 0 Then
        msg = msg & "FAILED MCT-02_Spur_Gear_m2_z30: " & Err.Description & vbCrLf
    Else
        msg = msg & "OK     MCT-02_Spur_Gear_m2_z30" & vbCrLf
    End If
    Err.Clear
    Build_MCT03
    If Err.Number <> 0 Then
        msg = msg & "FAILED MCT-03_GT2_Pulley_20T: " & Err.Description & vbCrLf
    Else
        msg = msg & "OK     MCT-03_GT2_Pulley_20T" & vbCrLf
    End If
    Err.Clear
    Build_MCT04A
    If Err.Number <> 0 Then
        msg = msg & "FAILED MCT-04-1_Oldham_Hub: " & Err.Description & vbCrLf
    Else
        msg = msg & "OK     MCT-04-1_Oldham_Hub" & vbCrLf
    End If
    Err.Clear
    Build_MCT04B
    If Err.Number <> 0 Then
        msg = msg & "FAILED MCT-04-2_Oldham_Disc: " & Err.Description & vbCrLf
    Else
        msg = msg & "OK     MCT-04-2_Oldham_Disc" & vbCrLf
    End If
    Err.Clear
    Build_MCT05
    If Err.Number <> 0 Then
        msg = msg & "FAILED MCT-05_Arm_Link_1: " & Err.Description & vbCrLf
    Else
        msg = msg & "OK     MCT-05_Arm_Link_1" & vbCrLf
    End If
    Err.Clear
    Build_MCT06
    If Err.Number <> 0 Then
        msg = msg & "FAILED MCT-06_SC8UU_Bearing_Block: " & Err.Description & vbCrLf
    Else
        msg = msg & "OK     MCT-06_SC8UU_Bearing_Block" & vbCrLf
    End If
    Err.Clear
    Build_MCT07
    If Err.Number <> 0 Then
        msg = msg & "FAILED MCT-07_Robot_Chassis: " & Err.Description & vbCrLf
    Else
        msg = msg & "OK     MCT-07_Robot_Chassis" & vbCrLf
    End If
    Err.Clear
    Build_MCT08
    If Err.Number <> 0 Then
        msg = msg & "FAILED MCT-08_T8_Nut_Carrier: " & Err.Description & vbCrLf
    Else
        msg = msg & "OK     MCT-08_T8_Nut_Carrier" & vbCrLf
    End If
    Err.Clear
    Build_MCT09
    If Err.Number <> 0 Then
        msg = msg & "FAILED MCT-09_Ultrasonic_Bracket: " & Err.Description & vbCrLf
    Else
        msg = msg & "OK     MCT-09_Ultrasonic_Bracket" & vbCrLf
    End If
    Err.Clear
    Build_MCT10A
    If Err.Number <> 0 Then
        msg = msg & "FAILED MCT-10-1_Sun_Gear_z18: " & Err.Description & vbCrLf
    Else
        msg = msg & "OK     MCT-10-1_Sun_Gear_z18" & vbCrLf
    End If
    Err.Clear
    Build_MCT10B
    If Err.Number <> 0 Then
        msg = msg & "FAILED MCT-10-2_Planet_Gear_z18: " & Err.Description & vbCrLf
    Else
        msg = msg & "OK     MCT-10-2_Planet_Gear_z18" & vbCrLf
    End If
    Err.Clear
    Build_MCT10C
    If Err.Number <> 0 Then
        msg = msg & "FAILED MCT-10-3_Ring_Gear_Housing_z54: " & Err.Description & vbCrLf
    Else
        msg = msg & "OK     MCT-10-3_Ring_Gear_Housing_z54" & vbCrLf
    End If
    On Error GoTo 0
    MsgBox msg, vbInformation, "MCT parts"
End Sub
