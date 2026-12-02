Attribute VB_Name = "Mod_MCT07"
' ===================================================================
'  MCT-07_Robot_Chassis
'  SolidWorks VBA macro - builds a native .SLDPRT with a named feature tree
'  Author: Ibrahim Mohamed Ibrahim Aly Noor
'  HOW TO RUN: Tools > Macro > New... (save e.g. as Mod_MCT07.swp), in the VBA editor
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

Sub main()
    Set swApp = Application.SldWorks
    Build_MCT07
    MsgBox "MCT-07_Robot_Chassis.SLDPRT built and saved next to the macro.", vbInformation
End Sub
