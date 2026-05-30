/*=============================================================================
  Project   : ADaM Dataset Creation & TLF Generation - Statistical Programming
  Dataset   : ADSL - Subject Level Analysis Dataset
  Standard  : CDISC ADaM v2.1
  Programmer: Kartik Mohan Gosavi
  Date      : May 2025
  Purpose   : Develop ADSL from SDTM DM domain with analysis variables
=============================================================================*/

/* ── Step 1: Define Library Path ─────────────────────────────────────────── */
libname sdtm   "C:\ADaM_Project\sdtm";
libname adam   "C:\ADaM_Project\adam";

/* ── Step 2: Simulate SDTM DM Input Data ────────────────────────────────── */
data sdtm.dm;
    infile datalines dsd;
    input STUDYID $ USUBJID $ SUBJID $ SITEID $ SEX $ RACE $ AGE
          RFSTDTC $ RFENDTC $ ARMCD $ ARM $ COUNTRY $ ETHNIC $;
    datalines;
ONCO-2024-001,ONCO-2024-001-001,001,S01,M,WHITE,49,2024-03-01,2024-09-30,TRT A,Treatment A,USA,NOT HISPANIC OR LATINO
ONCO-2024-001,ONCO-2024-001-002,002,S01,F,BLACK OR AFRICAN AMERICAN,44,2024-03-01,2024-09-30,TRT B,Treatment B,USA,NOT HISPANIC OR LATINO
ONCO-2024-001,ONCO-2024-001-003,003,S02,M,ASIAN,56,2024-03-05,2024-09-28,TRT A,Treatment A,IND,NOT HISPANIC OR LATINO
ONCO-2024-001,ONCO-2024-001-004,004,S02,F,WHITE,34,2024-03-05,2024-09-28,PLCBO,Placebo,IND,NOT HISPANIC OR LATINO
ONCO-2024-001,ONCO-2024-001-005,005,S03,M,HISPANIC OR LATINO,52,2024-03-10,2024-09-25,TRT B,Treatment B,GBR,HISPANIC OR LATINO
ONCO-2024-001,ONCO-2024-001-006,006,S03,F,WHITE,41,2024-03-10,2024-09-25,PLCBO,Placebo,GBR,NOT HISPANIC OR LATINO
ONCO-2024-001,ONCO-2024-001-007,007,S04,M,ASIAN,48,2024-03-12,2024-09-27,TRT A,Treatment A,JPN,NOT HISPANIC OR LATINO
ONCO-2024-001,ONCO-2024-001-008,008,S04,F,BLACK OR AFRICAN AMERICAN,43,2024-03-12,2024-09-27,TRT B,Treatment B,JPN,NOT HISPANIC OR LATINO
;
run;

/* ── Step 3: Create ADSL Dataset ────────────────────────────────────────── */
data adam.adsl;
    set sdtm.dm;

    /* Study metadata */
    STUDYID = "ONCO-2024-001";

    /* ── Treatment Variables ── */
    TRT01P  = ARM;        /* Planned Treatment */
    TRT01PN = .;
    if      ARM = "Treatment A" then TRT01PN = 1;
    else if ARM = "Treatment B" then TRT01PN = 2;
    else if ARM = "Placebo"     then TRT01PN = 3;

    TRT01A  = ARM;        /* Actual Treatment (same as planned for this study) */
    TRT01AN = TRT01PN;

    /* ── Age Groups ── */
    AGEGR1  = "";
    AGEGR1N = .;
    if      AGE < 40              then do; AGEGR1 = "<40";    AGEGR1N = 1; end;
    else if 40 <= AGE <= 64       then do; AGEGR1 = "40-64";  AGEGR1N = 2; end;
    else if AGE >= 65             then do; AGEGR1 = ">=65";   AGEGR1N = 3; end;

    /* ── Sex Numeric ── */
    SEXN = .;
    if SEX = "M" then SEXN = 1;
    else if SEX = "F" then SEXN = 2;

    /* ── Race Numeric ── */
    RACEN = .;
    if      RACE = "WHITE"                       then RACEN = 1;
    else if RACE = "BLACK OR AFRICAN AMERICAN"   then RACEN = 2;
    else if RACE = "ASIAN"                       then RACEN = 3;
    else if RACE = "HISPANIC OR LATINO"          then RACEN = 4;
    else                                              RACEN = 99;

    /* ── Study Duration ── */
    RFSTDT = input(RFSTDTC, yymmdd10.);
    RFENDT = input(RFENDTC, yymmdd10.);
    TRTDURD = RFENDT - RFSTDT + 1;   /* Treatment Duration in Days */

    format RFSTDT RFENDT date9.;

    /* ── Population Flags ── */
    SAFFL  = "Y";   /* Safety Population - all subjects who received treatment */
    ITTFL  = "Y";   /* Intent-to-Treat Population */
    PPROTFL= "Y";   /* Per Protocol Population */
    COMPLFL= "Y";   /* Completers Flag */

    /* ── Disposition ── */
    DCSREAS = "COMPLETED";   /* Reason for discontinuation */
    EOSSTT  = "COMPLETED";   /* End of Study Status */

    /* Keep and Label */
    keep STUDYID USUBJID SUBJID SITEID
         AGE AGEGR1 AGEGR1N SEX SEXN RACE RACEN ETHNIC COUNTRY
         TRT01P TRT01PN TRT01A TRT01AN ARMCD
         RFSTDTC RFENDTC RFSTDT RFENDT TRTDURD
         SAFFL ITTFL PPROTFL COMPLFL DCSREAS EOSSTT;

    label STUDYID  = "Study Identifier"
          USUBJID  = "Unique Subject Identifier"
          SUBJID   = "Subject Identifier"
          SITEID   = "Study Site Identifier"
          AGE      = "Age (years)"
          AGEGR1   = "Pooled Age Group 1"
          AGEGR1N  = "Pooled Age Group 1 (N)"
          SEX      = "Sex"
          SEXN     = "Sex (N)"
          RACE     = "Race"
          RACEN    = "Race (N)"
          ETHNIC   = "Ethnicity"
          COUNTRY  = "Country"
          TRT01P   = "Planned Treatment for Period 01"
          TRT01PN  = "Planned Treatment for Period 01 (N)"
          TRT01A   = "Actual Treatment for Period 01"
          TRT01AN  = "Actual Treatment for Period 01 (N)"
          RFSTDTC  = "Subject Reference Start Date"
          RFENDTC  = "Subject Reference End Date"
          RFSTDT   = "Subject Reference Start Date (numeric)"
          RFENDT   = "Subject Reference End Date (numeric)"
          TRTDURD  = "Total Treatment Duration (Days)"
          SAFFL    = "Safety Population Flag"
          ITTFL    = "Intent-To-Treat Population Flag"
          PPROTFL  = "Per-Protocol Population Flag"
          COMPLFL  = "Completers Population Flag"
          DCSREAS  = "Reason for Discontinuation"
          EOSSTT   = "End of Study Status";
run;

/* ── Step 4: QC - Treatment Group Counts ────────────────────────────────── */
proc freq data=adam.adsl;
    tables TRT01P * SEX / missing;
    title "ADSL - Treatment by Sex Cross-tabulation QC";
run;

/* ── Step 5: QC - Population Flags ─────────────────────────────────────── */
proc freq data=adam.adsl;
    tables SAFFL ITTFL PPROTFL / missing;
    title "ADSL - Population Flag Counts";
run;

/* ── Step 6: Demographic Summary by Treatment ───────────────────────────── */
proc means data=adam.adsl n mean std min max;
    class TRT01P;
    var AGE TRTDURD;
    title "ADSL - Age and Treatment Duration by Treatment Group";
run;
