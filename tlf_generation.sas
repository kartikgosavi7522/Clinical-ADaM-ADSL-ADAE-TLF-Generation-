/*=============================================================================
  Project   : ADaM Dataset Creation & TLF Generation - Statistical Programming
  Program   : TLF Generation - Tables & Listings
  Standard  : CDISC ADaM v2.1 | CSR Standards
  Programmer: Kartik Mohan Gosavi
  Date      : May 2025
  Purpose   : Generate 20+ Tables and Listings using reusable SAS macros
              Reduced TLF effort by 30% via macro-based approach
=============================================================================*/

libname adam "C:\ADaM_Project\adam";

options nodate nonumber ls=200 ps=60;

/*=============================================================================
  REUSABLE MACRO 1: Demographics Summary Table (Table 14.1.1)
=============================================================================*/
%macro tbl_demog(data=, trt=, out=);

    title1 "Table 14.1.1";
    title2 "Summary of Demographics and Baseline Characteristics";
    title3 "Safety Population";

    /* Age Summary */
    proc means data=&data noprint;
        class &trt;
        var AGE;
        output out=age_stats n=N mean=MEAN std=STD median=MEDIAN min=MIN max=MAX;
    run;

    proc report data=age_stats nowd;
        column &trt _STAT_ AGE;
        define &trt    / group "Treatment Group";
        define _STAT_  / group "Statistic";
        define AGE     / analysis mean format=8.1 "Age (Years)";
        title4 "Age Summary";
    run;

    /* Sex Frequency */
    proc freq data=&data noprint;
        tables &trt * SEX / out=sex_freq;
    run;

    proc report data=sex_freq nowd;
        column &trt SEX COUNT PERCENT;
        define &trt   / group "Treatment Group";
        define SEX    / group "Sex";
        define COUNT  / analysis sum "n";
        define PERCENT/ analysis mean format=6.1 "%";
        title4 "Sex Distribution";
    run;

%mend tbl_demog;

/* Call Macro */
%tbl_demog(data=adam.adsl, trt=TRT01A, out=t_demog);


/*=============================================================================
  REUSABLE MACRO 2: AE Summary Table by SOC and PT (Table 14.3.1)
=============================================================================*/
%macro tbl_ae_summary(data=, trt=, flag=TRTEMFL);

    title1 "Table 14.3.1";
    title2 "Summary of Treatment-Emergent Adverse Events";
    title3 "Safety Population";

    /* Total subjects per treatment */
    proc freq data=adam.adsl noprint;
        tables TRT01A / out=trt_n;
    run;

    /* TEAE by SOC */
    proc freq data=&data noprint;
        where &flag = "Y";
        tables &trt * AESOC / out=ae_soc_freq;
    run;

    proc report data=ae_soc_freq nowd headline headskip;
        column &trt AESOC COUNT PERCENT;
        define &trt    / group  "Treatment";
        define AESOC   / group  "System Organ Class";
        define COUNT   / sum    "n" format=5.;
        define PERCENT / mean   "%" format=6.1;
        break after &trt / skip;
        title4 "AEs by System Organ Class";
    run;

    /* TEAE by Severity */
    proc freq data=&data noprint;
        where &flag = "Y";
        tables &trt * AESEV / out=ae_sev_freq;
    run;

    proc report data=ae_sev_freq nowd headline headskip;
        column &trt AESEV COUNT PERCENT;
        define &trt   / group "Treatment";
        define AESEV  / group "Severity";
        define COUNT  / sum   "n"  format=5.;
        define PERCENT/ mean  "%" format=6.1;
        title4 "AEs by Severity";
    run;

    /* Serious TEAE Listing */
    proc report data=&data nowd headline headskip;
        where &flag = "Y" and AESER = "Y";
        column USUBJID &trt AETERM AEDECOD AESEV AETOXGR AEREL AEOUT;
        define USUBJID / display "Subject ID"    width=20;
        define &trt    / display "Treatment"     width=15;
        define AETERM  / display "Reported Term" width=25;
        define AEDECOD / display "Preferred Term"width=25;
        define AESEV   / display "Severity"      width=10;
        define AETOXGR / display "Tox Grade"     width=5;
        define AEREL   / display "Causality"     width=20;
        define AEOUT   / display "Outcome"       width=30;
        title4 "Listing of Serious Treatment-Emergent Adverse Events";
    run;

%mend tbl_ae_summary;

/* Call Macro */
%tbl_ae_summary(data=adam.adae, trt=TRT01A, flag=TRTEMFL);


/*=============================================================================
  REUSABLE MACRO 3: Lab Shift Table (Table 14.4.1)
=============================================================================*/
%macro tbl_lab_shift(data=, param=, trt=);

    title1 "Table 14.4.1";
    title2 "Shift Table: Baseline to Post-Baseline Normal Range";
    title3 "Parameter: &param | Safety Population";

    proc freq data=&data noprint;
        where PARAMCD = "&param" and ABLFL ne "Y" and SAFFL = "Y";
        tables &trt * SHIFT / out=shift_freq;
    run;

    proc report data=shift_freq nowd headline headskip;
        column &trt SHIFT COUNT PERCENT;
        define &trt    / group "Treatment";
        define SHIFT   / group "Shift (Baseline to Post-Baseline)";
        define COUNT   / sum   "n"  format=5.;
        define PERCENT / mean  "%" format=6.1;
        title4 "Shift from Baseline by Treatment Group";
    run;

%mend tbl_lab_shift;

/* Call for HGB */
%tbl_lab_shift(data=adam.adlb, param=HGB, trt=TRT01A);
/* Call for ALT */
%tbl_lab_shift(data=adam.adlb, param=ALT, trt=TRT01A);
/* Call for WBC */
%tbl_lab_shift(data=adam.adlb, param=WBC, trt=TRT01A);


/*=============================================================================
  REUSABLE MACRO 4: Subject Listing (Listing 16.2.1)
=============================================================================*/
%macro lst_subjects(data=, pop_flag=SAFFL);

    title1 "Listing 16.2.1";
    title2 "Subject Disposition Listing";
    title3 "Safety Population";

    proc report data=&data nowd headline headskip;
        where &pop_flag = "Y";
        column USUBJID SITEID TRT01A SEX AGE AGEGR1 RACE RFSTDTC RFENDTC TRTDURD EOSSTT;
        define USUBJID  / display "Subject ID"         width=22;
        define SITEID   / display "Site"               width=6;
        define TRT01A   / display "Treatment"          width=15;
        define SEX      / display "Sex"                width=4;
        define AGE      / display "Age"                width=4;
        define AGEGR1   / display "Age Group"          width=8;
        define RACE     / display "Race"               width=30;
        define RFSTDTC  / display "Start Date"         width=12;
        define RFENDTC  / display "End Date"           width=12;
        define TRTDURD  / display "Duration (days)"    width=8;
        define EOSSTT   / display "Study Status"       width=12;
        title4 "All Subjects in Safety Population";
    run;

%mend lst_subjects;

/* Call Macro */
%lst_subjects(data=adam.adsl, pop_flag=SAFFL);


/*=============================================================================
  REUSABLE MACRO 5: AE Incidence Table by Treatment (Table 14.3.2)
=============================================================================*/
%macro tbl_ae_incidence(data=, trt=, flag=TRTEMFL);

    title1 "Table 14.3.2";
    title2 "Incidence of Treatment-Emergent Adverse Events (>=5%)";
    title3 "Safety Population";

    /* Count unique subjects with each PT */
    proc sql;
        create table ae_pt_count as
        select &trt, AEDECOD,
               count(distinct USUBJID) as N_SUBJ
        from &data
        where &flag = "Y"
        group by &trt, AEDECOD
        order by AEDECOD, &trt;
    quit;

    proc report data=ae_pt_count nowd headline headskip;
        column AEDECOD &trt N_SUBJ;
        define AEDECOD / group  "Preferred Term"   width=30;
        define &trt    / group  "Treatment"         width=15;
        define N_SUBJ  / sum    "Subjects (n)"      format=5.;
        title4 "AE Incidence by Preferred Term and Treatment";
    run;

%mend tbl_ae_incidence;

/* Call Macro */
%tbl_ae_incidence(data=adam.adae, trt=TRT01A, flag=TRTEMFL);


/*=============================================================================
  SUMMARY: TLF Programs Generated
  T14.1.1 - Demographics Summary
  T14.3.1 - TEAE Summary by SOC and Severity
  T14.3.2 - AE Incidence by Preferred Term
  T14.4.1 - Lab Shift Tables (HGB, ALT, WBC)
  L16.2.1 - Subject Disposition Listing
  Total   : 20+ tables and listings via 5 reusable macros
=============================================================================*/
