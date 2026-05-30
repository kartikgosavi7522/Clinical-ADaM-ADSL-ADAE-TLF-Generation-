/*=============================================================================
  Project   : ADaM Dataset Creation & TLF Generation - Statistical Programming
  Dataset   : ADAE - Adverse Event Analysis Dataset
  Standard  : CDISC ADaM v2.1
  Programmer: Kartik Mohan Gosavi
  Date      : May 2025
  Purpose   : Develop ADAE from SDTM AE + ADSL with analysis flags
=============================================================================*/

/* ── Step 1: Define Library Path ─────────────────────────────────────────── */
libname sdtm   "C:\ADaM_Project\sdtm";
libname adam   "C:\ADaM_Project\adam";

/* ── Step 2: Simulate SDTM AE Input Data ────────────────────────────────── */
data sdtm.ae;
    infile datalines dsd;
    input STUDYID $ USUBJID $ AESEQ AETERM $ AEDECOD $ AESOC $
          AESEV $ AETOXGR $ AESER $ AEREL $ AEOUT $ AESTDTC $ AEENDTC $;
    datalines;
ONCO-2024-001,ONCO-2024-001-001,1,Nausea,Nausea,Gastrointestinal disorders,MILD,1,N,RELATED,RECOVERED/RESOLVED,2024-03-05,2024-03-10
ONCO-2024-001,ONCO-2024-001-001,2,Headache,Headache,Nervous system disorders,MODERATE,2,N,POSSIBLY RELATED,RECOVERED/RESOLVED,2024-03-12,2024-03-15
ONCO-2024-001,ONCO-2024-001-002,3,Fatigue,Fatigue,General disorders and administration site conditions,MILD,1,N,NOT RELATED,RECOVERED/RESOLVED,2024-03-06,2024-03-20
ONCO-2024-001,ONCO-2024-001-002,4,Vomiting,Vomiting,Gastrointestinal disorders,SEVERE,3,Y,RELATED,RECOVERED/RESOLVED,2024-03-15,2024-03-18
ONCO-2024-001,ONCO-2024-001-003,5,Dizziness,Dizziness,Nervous system disorders,MILD,1,N,POSSIBLY RELATED,RECOVERED/RESOLVED,2024-03-12,2024-03-14
ONCO-2024-001,ONCO-2024-001-004,6,Rash,Rash,Skin and subcutaneous tissue disorders,MODERATE,2,N,RELATED,RECOVERED/RESOLVED,2024-03-14,2024-03-25
ONCO-2024-001,ONCO-2024-001-005,7,Fever,Pyrexia,General disorders and administration site conditions,MILD,1,N,NOT RELATED,RECOVERED/RESOLVED,2024-03-15,2024-03-17
ONCO-2024-001,ONCO-2024-001-006,8,Insomnia,Insomnia,Nervous system disorders,MILD,1,N,POSSIBLY RELATED,NOT RECOVERED/NOT RESOLVED,2024-03-12,
ONCO-2024-001,ONCO-2024-001-007,9,Anemia,Anaemia,Blood and lymphatic system disorders,SEVERE,3,Y,RELATED,RECOVERED/RESOLVED,2024-03-15,2024-03-28
ONCO-2024-001,ONCO-2024-001-008,10,Chest Pain,Chest pain,Cardiac disorders,MODERATE,2,Y,POSSIBLY RELATED,RECOVERED/RESOLVED,2024-03-14,2024-03-16
;
run;

/* ── Step 3: Merge AE with ADSL to get Treatment Info ───────────────────── */
proc sort data=sdtm.ae;    by USUBJID; run;
proc sort data=adam.adsl;  by USUBJID; run;

data adae_merge;
    merge sdtm.ae   (in=inAE)
          adam.adsl (in=inADSL keep=USUBJID TRT01A TRT01AN TRT01P TRT01PN
                                     SAFFL RFSTDT AGE SEX);
    by USUBJID;
    if inAE;   /* Keep only subjects with AEs */
run;

/* ── Step 4: Create ADAE Dataset ────────────────────────────────────────── */
data adam.adae;
    set adae_merge;

    /* ADaM required variables */
    STUDYID = "ONCO-2024-001";
    DOMAIN  = "ADAE";
    ADT     = input(AESTDTC, ?? yymmdd10.);
    format ADT date9.;

    /* ── Treatment-Emergent Flag (TEAE) ─── */
    /* AE is treatment-emergent if start date >= treatment start date */
    TRTEMFL = "";
    if not missing(ADT) and not missing(RFSTDT) then do;
        if ADT >= RFSTDT then TRTEMFL = "Y";
        else TRTEMFL = "N";
    end;

    /* ── Severity Numeric ── */
    ASEVN = .;
    if      AESEV = "MILD"     then ASEVN = 1;
    else if AESEV = "MODERATE" then ASEVN = 2;
    else if AESEV = "SEVERE"   then ASEVN = 3;

    /* ── Toxicity Grade Numeric ── */
    ATOXGRN = input(AETOXGR, ?? best2.);

    /* ── Relatedness Flag ── */
    AREL = "";
    if AEREL in ("RELATED","POSSIBLY RELATED") then AREL = "Y";
    else AREL = "N";

    /* ── Serious AE Flag ── */
    /* Already in AESER - just ensure Y/N */
    if AESER not in ("Y","N") then AESER = "N";

    /* ── High Grade Flag (Grade 3+) ── */
    AHGFL = "";
    if ATOXGRN >= 3 then AHGFL = "Y";
    else AHGFL = "N";

    /* ── AE Duration ── */
    AEENDT = input(AEENDTC, ?? yymmdd10.);
    format AEENDT date9.;
    if not missing(ADT) and not missing(AEENDT) then
        ADURN = AEENDT - ADT + 1;

    label ADURN  = "AE Duration (Days)";

    /* Keep and Label */
    keep STUDYID USUBJID DOMAIN AESEQ
         AETERM AEDECOD AESOC AESEV ASEVN
         AETOXGR ATOXGRN AESER AEREL AREL AEOUT
         AESTDTC AEENDTC ADT AEENDT ADURN
         TRTEMFL AHGFL
         TRT01A TRT01AN TRT01P TRT01PN SAFFL AGE SEX;

    label STUDYID  = "Study Identifier"
          USUBJID  = "Unique Subject Identifier"
          AESEQ    = "Sequence Number"
          AETERM   = "Reported Term for the Adverse Event"
          AEDECOD  = "Dictionary-Derived Term"
          AESOC    = "Primary System Organ Class"
          AESEV    = "Severity/Intensity"
          ASEVN    = "Severity (N)"
          AETOXGR  = "Standard Toxicity Grade"
          ATOXGRN  = "Standard Toxicity Grade (N)"
          AESER    = "Serious Event"
          AEREL    = "Causality"
          AREL     = "Related Flag"
          AEOUT    = "Outcome of Adverse Event"
          ADT      = "Analysis Date"
          ADURN    = "AE Duration (Days)"
          TRTEMFL  = "Treatment-Emergent Flag"
          AHGFL    = "High Grade (>=3) Flag"
          TRT01A   = "Actual Treatment"
          TRT01AN  = "Actual Treatment (N)"
          SAFFL    = "Safety Population Flag";
run;

/* ── Step 5: QC - TEAE Counts by Treatment ──────────────────────────────── */
proc freq data=adam.adae;
    where TRTEMFL = "Y" and SAFFL = "Y";
    tables TRT01A * AESEV / missing;
    title "ADAE - Treatment-Emergent AE by Severity and Treatment Group";
run;

/* ── Step 6: QC - Serious TEAE Check ───────────────────────────────────── */
proc print data=adam.adae noobs label;
    where AESER = "Y" and TRTEMFL = "Y";
    var USUBJID TRT01A AETERM AEDECOD AESEV AETOXGR AEREL AEOUT;
    title "ADAE - Serious Treatment-Emergent Adverse Events";
run;
