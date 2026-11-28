---
name: desktop-word-com-access
description: Read or surgically edit an already-open SharePoint document through the user's authenticated desktop Word COM session on Windows, preserving live edits, IRM protection, review markup, and cloud identity. Use when downloaded DOCX files are rights-managed or stale, or the live Word document is the required source of truth.
---

# Desktop Word COM Access

## Scope and safeguards

Use the user's already-authenticated desktop Word session. Attach to the exact
open document through the Running Object Table (ROT), inspect its live state,
make only authorized edits through native Word ranges, and save with
`Document.Save()`.

This workflow has worked with a SharePoint document whose downloaded bytes were
rights-managed/encrypted. Word retained the existing IRM policy while saving.
Do not assume it bypasses protection or grants additional permissions.

- The intended document must already be open in desktop Word.
- Use an STA PowerShell process on Windows. PowerShell 7 was the verified host.
  If necessary, start `pwsh -NoProfile -STA` and run the workflow there.
- Resolve and verify the complete canonical SharePoint `FullName` before editing.
  A sharing link, filename, or window title is not sufficient identification.
- WorkIQ can help resolve a document's location; its authentication does not
  authenticate an unrelated browser session.
- Read `Document.Content.Text` and relevant live tables before editing. They
  include the user's unsaved changes.
- Do not create another Word application or open a replacement document.
- Do not substitute downloaded DOCX files, raw package/XML reconstruction,
  python-docx, or potentially stale OneDrive copies for the live document.
- Never strip IRM, change sensitivity/protection settings, accept or reject
  existing tracked changes, delete unrelated comments, or disable tracking to
  force an edit.
- Do not close the document or call `Application.Quit()`.
- For read-only requests, inspect without editing or saving.

## 1. Attach to the exact live document

PowerShell 7 could not directly invoke `EnumRunning` on the returned
`System.__ComObject`. Enumerate the ROT inside a typed C# helper, then use the
returned Word document for normal COM automation.

Use a fresh PowerShell process for this snippet, or reuse an already-loaded
`LiveWordRot` type rather than adding it twice. Keep attachment, inspection,
editing, and verification in the same process; `$doc` does not survive a new
PowerShell tool invocation.

```powershell
$ErrorActionPreference = 'Stop'

if ([Threading.Thread]::CurrentThread.ApartmentState -ne 'STA') {
    throw 'Use an STA PowerShell process before attaching to Word.'
}

Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Runtime.InteropServices.ComTypes;

public static class LiveWordRot
{
    [DllImport("ole32.dll")]
    static extern int GetRunningObjectTable(
        int reserved, out IRunningObjectTable table);

    [DllImport("ole32.dll")]
    static extern int CreateBindCtx(
        int reserved, out IBindCtx context);

    public static object Find(string target)
    {
        IRunningObjectTable table;
        IBindCtx context;
        Marshal.ThrowExceptionForHR(GetRunningObjectTable(0, out table));
        Marshal.ThrowExceptionForHR(CreateBindCtx(0, out context));

        IEnumMoniker enumerator;
        table.EnumRunning(out enumerator);
        var monikers = new IMoniker[1];
        object document = null;

        while (enumerator.Next(1, monikers, IntPtr.Zero) == 0)
        {
            string name;
            monikers[0].GetDisplayName(context, null, out name);

            if (string.Equals(
                Uri.UnescapeDataString(name),
                target,
                StringComparison.OrdinalIgnoreCase))
            {
                if (document != null)
                    throw new Exception("Ambiguous ROT document.");

                table.GetObject(monikers[0], out document);
            }
        }

        if (document == null)
            throw new Exception("Exact document not found in ROT.");

        return document;
    }
}
'@

$expectedFullName = 'REPLACE WITH THE VERIFIED CANONICAL SHAREPOINT URL'
if ($expectedFullName -eq 'REPLACE WITH THE VERIFIED CANONICAL SHAREPOINT URL') {
    throw 'Set the verified canonical document URL before attaching.'
}
$expectedFullName = [Uri]::UnescapeDataString($expectedFullName)
$doc = [LiveWordRot]::Find($expectedFullName)

if ([Uri]::UnescapeDataString([string]$doc.FullName) -ine $expectedFullName) {
    throw 'FullName mismatch; do not edit.'
}

$liveText = [string]$doc.Content.Text
$state = [pscustomobject]@{
    FullName          = [string]$doc.FullName
    ReadOnly          = [bool]$doc.ReadOnly
    Saved             = [bool]$doc.Saved
    TrackRevisions    = [bool]$doc.TrackRevisions
    Comments          = [int]$doc.Comments.Count
    Revisions         = [int]$doc.Revisions.Count
    PermissionEnabled = [bool]$doc.Permission.Enabled
    PermissionCount   = [int]$doc.Permission.Count
    PolicyName        = [string]$doc.Permission.PolicyName
    TableCount        = [int]$doc.Tables.Count
    WindowHandle      = $doc.Application.Hwnd
    OpenDocuments     = $doc.Application.Documents.Count
}

$state
$liveText

for ($t = 1; $t -le $doc.Tables.Count; $t++) {
    $table = $doc.Tables.Item($t)
    for ($r = 1; $r -le $table.Rows.Count; $r++) {
        $row = $table.Rows.Item($r)
        Write-Output ([string]$row.Range.Text)
    }
}
```

Stop and report attachment or inspection errors. Do not fall back to a new
document. If a table's merged cells prevent row enumeration, inspect native
cell/range objects instead; do not reconstruct the table.

## 2. Preflight every requested edit

Before making the first change:

1. Confirm editing is authorized and `$doc.ReadOnly` is false. A readable
   document is not necessarily editable.
2. Capture live text, protection/review settings, relevant table row/cell counts,
   and non-target hyperlinks needed for verification.
3. Locate targets through native Word ranges, not display-text offsets.
4. Confirm each range is inside the intended section or table cell, matches the
   requested target, and contains no unrelated text or existing comment/revision
   anchors.
5. Define the exact expected resulting text and preserved content.

If a target overlaps existing review markup, resolve the intended behavior
before editing. Do not delete anchors or assume preservation from unchanged
counts alone.

## 3. Make surgical native Word edits

- Use `Range.Duplicate` and native Word operations.
- Do not replace `Document.Content.Text` or rebuild a table for a narrow edit.
- Apply deletions from the highest `Range.Start` to the lowest to avoid shifting
  remaining targets.
- Preserve the existing `TrackRevisions` setting. When tracking is enabled,
  requested edits may create new revisions; preserve existing markup and verify
  the agreed tracked-edit behavior.
- Group changes as one user-visible undo operation:

  ```powershell
  if ($doc.ReadOnly) {
      throw 'The live document is read-only; do not edit.'
  }

  $undo = $doc.Application.UndoRecord
  $undo.StartCustomRecord('Describe the requested edit')
  try {
      # Apply only the preflighted native Word range edits here.
  } finally {
      $undo.EndCustomRecord()
  }
  ```

### Example: remove standalone hyperlink paragraphs in table cells

Check the hyperlink's actual `Address`, not only its display text. Confirm the
paragraph contains only the requested link and paragraph markers.

- `Hyperlink.Delete()` removes hyperlink behavior but leaves displayed text.
  Use the hyperlink's `Range.Delete()` when the visible link text must go.
- For a non-final standalone link paragraph, delete its paragraph range to
  remove both the link and the paragraph break.
- A final table-cell paragraph can end in `CR + CHAR(7)`. Never delete those
  end-of-cell markers. Delete only the hyperlink range in that case; an empty
  final paragraph may remain.
- Word positions include field structures. Do not calculate ranges from
  display-text lengths.

Correct: delete only preflighted target ranges and preserve the cell markers.
Incorrect: replace the entire cell or document text to remove a few links.

## 4. Verify before saving

Compare resulting live text with the exact expected change. Verify:

- All requested targets changed, with unrelated text and hyperlinks preserved.
- Relevant table structure and row/cell counts are unchanged.
- Existing comments and revisions remain intact; any new revisions correspond
  only to authorized edits.
- Tracking and protection settings still match the captured state.

If editing or verification fails, report the error and any partial live changes.
Do not save a known-invalid result, silently replace the document, or blindly
undo unrelated user work.

## 5. Save natively and verify again

Use `Save`, not `SaveAs`, to retain the document's existing cloud identity and
protection:

```powershell
$doc.Save()
if (-not $doc.Saved) {
    throw 'Word has not confirmed the save.'
}
```

If Word is still saving, allow a bounded wait and check `Saved` again. Surface a
save failure rather than claiming success.

Through the same live document, verify:

- `FullName` still matches the verified canonical SharePoint document.
- Requested edits and preservation checks still hold.
- IRM enabled state, permission count, and policy name match the captured state.
- Comments, existing revisions, and tracking settings are preserved.
- The same Word window and document remain open.

Report the result as a **Word-confirmed native save**.
`Document.Saved` alone does not independently verify cloud synchronization.
