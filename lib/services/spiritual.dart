/// Short public-domain excerpts. Full texts to be bundled under assets/spiritual_content/
/// after proofreading against a trusted edition (NOT done yet).
const gitaVerse = 'कर्मण्येवाधिकारस्ते मा फलेषु कदाचन।\nमा कर्मफलहेतुर्भूर्मा ते सङ्गोऽस्त्वकर्मणि॥ (Bhagavad Gita 2.47)';
const hanumanChalisaOpening = 'श्रीगुरु चरन सरोज रज निज मनु मुकुरु सुधारि।\nबरनउँ रघुबर बिमल जसु जो दायकु फल चारि॥\nबुद्धिहीन तनु जानिके सुमिरौं पवन-कुमार।\nबल बुद्धि बिद्या देहु मोहि हरहु कलेस बिकार॥';
String spiritual(String kind) => switch (kind) { 'gita' => gitaVerse, 'hanuman' => hanumanChalisaOpening, _ => 'Take a slow breath in… and out. You are not alone.' };
