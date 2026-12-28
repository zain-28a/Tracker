# domain/export

- `export_bundle.dart`: `ExportBundle`, everything stored, as one value.
- `export_codec.dart`: `ExportCodec`, the versioned JSON document, and `ImportException`.
- `import_merge.dart`: `mergeById`, newest `updatedAt` wins.
- `csv_export.dart`: `CsvExport`, one row per field value with fixed columns.
