#!/usr/bin/env nextflow
/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
nf-core/seqinspector
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
Github : https://github.com/nf-core/seqinspector
Website: https://nf-co.re/seqinspector
Slack  : https://nfcore.slack.com/channels/seqinspector
----------------------------------------------------------------------------------------
 */

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
IMPORT FUNCTIONS / MODULES / SUBWORKFLOWS / WORKFLOWS
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
 */

include { SEQINSPECTOR             } from './workflows/seqinspector'
include { PIPELINE_INITIALISATION  } from './subworkflows/local/utils_nfcore_seqinspector_pipeline'
include { PIPELINE_COMPLETION      } from './subworkflows/local/utils_nfcore_seqinspector_pipeline'
include { PREPARE_GENOME           } from './subworkflows/local/prepare_genome'
include { UNTAR as UNTAR_KRAKEN2DB } from './modules/nf-core/untar'
include { getGenomeAttribute       } from 'plugin/nf-core-utils'
include { defineToolsList          } from './subworkflows/local/utils_nfcore_seqinspector_pipeline'
include { defineSubsampleToolsList } from './subworkflows/local/utils_nfcore_seqinspector_pipeline'

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
RUN MAIN WORKFLOW
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
 */

params {

    // Params without a default here take it from nextflow.config, which reads them before this block runs

    // ---- Input/output options ----

    // Path to comma-separated file containing information about the samples in the experiment.
    input: String?

    // Take a subset of reads for analysis.
    sample_size: Float = 0

    // The output directory where the results will be saved. You have to use absolute paths to storage on Cloud infrastructure.
    outdir: String?

    // Comma-separated string of tools to run
    tools: String?

    // Select some default setup for the tools to be run, tools can still be used to add tools
    tools_bundle: String = 'default'

    // Comma-separated string of tools to skip - overrides any other means of tools selection
    skip_tools: String?

    // Comma-separated string of tools to run on subsampled data. Tools not in this list run on original data.
    subsample_tools: String = 'fastqscreen,kraken2,picard_collecthsmetrics,picard_collectmultiplemetrics'

    // ---- Validation options ----

    // Arguments to pass to FQ lint
    fq_lint_args: String = ''

    // Whether to continue with the pipeline if linting fails for a single sample.
    continue_with_lint_fail: Boolean = true

    // Path to custom CheckQC config
    checkqc_config: Path?

    // ---- BBMap options ----

    // Turn on saving of BBMap Clumpify deduplicated reads
    save_bbmap_clumpify_reads: Boolean = false

    // Arguments to pass to BBMap Clumpify
    bbmap_clumpify_args: String = 'markduplicates=true'

    // ---- Kraken2 options ----

    // Path to Kraken2 database file, either a gzipped file or the path to the uncompressed database.
    kraken2_db: String?

    // Turn on saving of Kraken2-aligned reads
    kraken2_save_reads: Boolean = false

    // Turn on saving of Kraken2 per-read taxonomic assignment file
    kraken2_save_readclassifications: Boolean = false

    // Turn on saving of uncompressed Kraken2 DB
    kraken_save_uncompressed_db: Boolean = false

    // ---- Riker options ----

    // Arguments to pass to riker multi
    riker_args: String = '--tools alignment basic isize'

    // ---- Reference genome options ----

    // Name of iGenomes reference.
    genome: String?

    // Do not load the iGenomes reference config.
    igenomes_ignore: Boolean

    // The base path to the igenomes reference files
    igenomes_base: String

    // Path to FASTA genome file.
    fasta: String?

    // Fasta index for the reference fasta file provided.
    fai: String?

    // Sequence dictionary for the reference fasta file provided.
    dict: String?

    // Path to bwamem2 indices.
    bwamem2: String?

    // Path to bait intervals file.
    bait_intervals: Path?

    // A .csv of reference genomes to be mapped against by FastQ Screen
    fastq_screen_references: String = "${projectDir}/assets/example_fastq_screen_references.csv"

    // Path to a GTF/GFF gene model for riker RNA metrics. RNA metrics are only produced when `riker_args` includes `--tools rna`.
    rna_gene_model: Path?

    // Path to explicit ribosomal (rRNA) intervals (BED or Picard IntervalList) for riker RNA metrics, unioned with rRNA genes derived from the gene model by biotype.
    rna_ribosomal_intervals: Path?

    // Path to target intervals file.
    target_intervals: Path?

    // ---- Institutional config options ----

    // Git commit id for Institutional configs.
    custom_config_version: String

    // Base directory for Institutional configs.
    custom_config_base: String

    // Institutional config name.
    config_profile_name: String?

    // Institutional config description.
    config_profile_description: String?

    // Institutional config contact information.
    config_profile_contact: String?

    // Institutional config URL link.
    config_profile_url: String?

    // ---- Generic options ----

    // Display version and exit.
    version: Boolean = false

    // Method used to save pipeline results to output directory.
    publish_dir_mode: String

    // Email address for completion summary.
    email: String?

    // Email address for completion summary, only when pipeline fails.
    email_on_fail: String?

    // Send plain-text email instead of HTML.
    plaintext_email: Boolean = false

    // File size limit when attaching MultiQC reports to summary emails.
    max_multiqc_email_size: String = '25.MB'

    // Do not use coloured log outputs.
    monochrome_logs: Boolean

    // Base path / URL for data used in the modules
    modules_testdata_base_path: String

    // MultiQC report title. Printed as page header.
    multiqc_title: String?

    // Custom config file to supply to MultiQC.
    multiqc_config: Path?

    // Custom logo file to supply to MultiQC. File name must also be set in the MultiQC config file
    multiqc_logo: Path?

    // Custom MultiQC yaml file containing HTML including a methods description.
    multiqc_methods_description: Path?

    // Boolean whether to validate parameters against the schema at runtime
    validate_params: Boolean = true

    // Base URL or local path to location of pipeline test dataset files
    pipelines_testdata_base_path: String

    // Suffix to add to the trace report filename. Default is the date and time in the format yyyy-MM-dd_HH-mm-ss.
    trace_report_suffix: String

    // Display the help message.
    // Untyped: --help also takes a param name, e.g. --help genome
    help = false

    // Display the full detailed help message.
    help_full: Boolean = false

    // Display hidden parameters in the help message (only works when --help or --help_full are provided).
    show_hidden: Boolean = false

    // ---- Set in config, not in the schema ----

    // Genome references, keyed by --genome, set in config
    genomes: Map = [:]
}

workflow {

    main:
    def fasta   = resolveReference('fasta')
    def bwamem2 = resolveReference('bwamem2')
    def dict    = resolveReference('dict')
    def fai     = resolveReference('fai')
    def tools = defineToolsList(params.tools_bundle, params.tools, params.skip_tools, params.sample_size.toFloat())
    def subsample_tools = defineSubsampleToolsList(params.subsample_tools, tools)

    //
    // SUBWORKFLOW: Run initialisation tasks
    //

    PIPELINE_INITIALISATION(
        params.version,
        params.validate_params,
        params.monochrome_logs,
        args,
        params.outdir,
        params.input,
        params.help,
        params.help_full,
        params.show_hidden,
        tools,
        subsample_tools,
        fasta,
        params.kraken2_db,
        params.riker_args,
    )

    PREPARE_GENOME(
        fasta,
        bwamem2,
        dict,
        fai,
        params.genome ?: 'custom',
        tools,
    )

    // KRAKEN2_DB initialisation
    def ch_kraken2_db = channel.empty()
    if ('kraken2' in tools) {
        UNTAR_KRAKEN2DB(channel.fromPath(params.kraken2_db, checkIfExists: true).map { file -> [[id: 'kraken2_db'], file] }.filter { (params.kraken2_db.endsWith('.gz')) })
        ch_kraken2_db = params.kraken2_db.endsWith('.gz')
            ? UNTAR_KRAKEN2DB.out.untar.map { _meta, archive -> [archive] }.collect()
            : channel.fromPath(params.kraken2_db, checkIfExists: true).collect()
    }

    //
    // WORKFLOW: Run main workflow
    //
    NFCORE_SEQINSPECTOR(
        PIPELINE_INITIALISATION.out.samplesheet,
        PREPARE_GENOME.out.fasta,
        PREPARE_GENOME.out.bwamem2,
        PREPARE_GENOME.out.dict,
        PREPARE_GENOME.out.fai,
        tools,
        subsample_tools,
        ch_kraken2_db,
        params.kraken2_save_reads,
        params.kraken2_save_readclassifications,
        params.save_bbmap_clumpify_reads,
    )

    //
    // SUBWORKFLOW: Run completion tasks
    //
    PIPELINE_COMPLETION(
        params.email,
        params.email_on_fail,
        params.plaintext_email,
        params.outdir,
        params.monochrome_logs,
        NFCORE_SEQINSPECTOR.out.report_global.map { _meta, report -> [report] }.toList(),
    )

    publish:
    bam_bai                = NFCORE_SEQINSPECTOR.out.bam_bai
    chelae_reads           = NFCORE_SEQINSPECTOR.out.chelae_reads
    clumpify_reads         = NFCORE_SEQINSPECTOR.out.clumpify_reads
    kraken2_db             = ch_kraken2_db
    multiqc_global         = NFCORE_SEQINSPECTOR.out.data_global.mix(NFCORE_SEQINSPECTOR.out.plots_global, NFCORE_SEQINSPECTOR.out.report_global)
    multiqc_grouped_data   = NFCORE_SEQINSPECTOR.out.data_groups
    multiqc_grouped_plots  = NFCORE_SEQINSPECTOR.out.plots_groups
    multiqc_grouped_report = NFCORE_SEQINSPECTOR.out.report_groups
    references             = channel.empty().mix(
        PREPARE_GENOME.out.bwamem2,
        PREPARE_GENOME.out.dict,
        PREPARE_GENOME.out.fai,
    )
    reports                = channel.topic("multiqc_files")
    subsampled             = NFCORE_SEQINSPECTOR.out.subsampled
}

output {
    bam_bai {
        path { meta, bam, index ->
            bam >> "mapped/${meta.id}/"
            index >> "mapped/${meta.id}/"
        }
    }
    chelae_reads {
        path { meta, _fastq ->
            "chelae/${meta.id}/"
        }
    }
    clumpify_reads {
        path { meta, _fastq ->
            "bbmap/${meta.id}/"
        }
    }
    kraken2_db {
        path "kraken2_db"
    }
    multiqc_global {
        path "multiqc/global_report"
    }
    multiqc_grouped_data {
        path { meta, file ->
            file >> "multiqc/group_reports/${meta.id}/multiqc_data"
        }
    }
    multiqc_grouped_plots {
        path { meta, file ->
            file >> "multiqc/group_reports/${meta.id}/multiqc_plots"
        }
    }
    multiqc_grouped_report {
        path { meta, file ->
            file >> "multiqc/group_reports/${meta.id}/multiqc_report.html"
        }
    }
    references {
        path "references/"
    }
    reports {
        path { meta, process, tool, file ->
            file >> (tool == 'krona'
                ? "reports/kraken2/${tool}/${meta.id}/"
                : tool == 'picard'
                    ? "reports/${process.tokenize(':').last().toLowerCase()}/${meta.id}/"
                    : tool == 'rundirparser' || tool == 'seqfu'
                        ? "reports/${tool}/${meta.id}/${meta.id}_${file.name}"
                        : tool == 'toulligqc'
                            ? "reports/${tool}/"
                            : "reports/${tool}/${meta.id}/")
        }
    }
    subsampled {
        path { meta, _fastq ->
            "subsampled/${meta.id}/"
        }
    }
}

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
NAMED WORKFLOWS FOR PIPELINE
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
 */

//
// WORKFLOW: Run main analysis pipeline depending on type of input
//
workflow NFCORE_SEQINSPECTOR {
    take:
    samplesheet // channel: samplesheet read in from --input
    fasta
    bwamem2
    dict
    fai
    tools
    subsample_tools
    kraken2_db
    kraken2_save_reads
    kraken2_save_readclassifications
    save_bbmap_clumpify_reads

    main:
    //
    // WORKFLOW: Run pipeline
    //
    SEQINSPECTOR(
        samplesheet,
        params.bait_intervals,
        bwamem2,
        params.checkqc_config,
        fasta,
        params.fastq_screen_references,
        params.multiqc_config,
        params.multiqc_logo,
        params.multiqc_methods_description,
        params.outdir,
        dict,
        fai,
        params.sample_size.toFloat() > 0 && params.sample_size.toFloat() < 1 ? params.sample_size.toFloat() : params.sample_size.toInteger(),
        tools,
        subsample_tools,
        params.target_intervals,
        params.rna_gene_model,
        params.rna_ribosomal_intervals,
        kraken2_db,
        kraken2_save_reads,
        kraken2_save_readclassifications,
        save_bbmap_clumpify_reads,
    )

    emit:
    bam_bai        = SEQINSPECTOR.out.bam_bai
    chelae_reads   = SEQINSPECTOR.out.chelae_reads
    clumpify_reads = SEQINSPECTOR.out.clumpify_reads
    data_global    = SEQINSPECTOR.out.data_global // channel: /path/to/multiqc_report.html
    data_groups    = SEQINSPECTOR.out.data_groups // channel: /path/to/multiqc_report.html
    plots_global   = SEQINSPECTOR.out.plots_global // channel: /path/to/multiqc_report.html
    plots_groups   = SEQINSPECTOR.out.plots_groups // channel: /path/to/multiqc_report.html
    report_global  = SEQINSPECTOR.out.report_global // channel: /path/to/multiqc_report.html
    report_groups  = SEQINSPECTOR.out.report_groups // channel: /path/to/multiqc_report.html
    subsampled     = SEQINSPECTOR.out.subsampled
}

// Resolve a reference param: 'false' turns it off, unset (null) falls back to the --genome attribute
def resolveReference(String name) {
    def value = params[name]
    return value == 'false' ? null : (value ?: getGenomeAttribute(name))
}
