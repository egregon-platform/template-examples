# Task input and selection state

Keep the current task's original input message (operation ID, facts and entities) unchanged until the result is accepted. Work from that message in your context; do not replace it with a retelling or copy the package into model-generated files.

Track the exact chosen model/fact pairs and their eligibility, unresolved candidates with the relevant card details, and searched themes and remaining gaps. Preserve the difference between eligible and relevant. Keep actual errors and truncation/completeness information until their consequences are resolved.

Do not print the raw search result and then a second full representation of it. Use Bash/Python to extract the needed fields from a saved result without an arbitrary extra cutoff; preserve all information still needed to assess the candidates.
