-- Publishes the library samples seeded as drafts in 0009 and 0010 (aartis,
-- stotras, mantras, home remedies), approved by the owner on 2026-12-16.
-- Only items still in draft are touched, so later edits stand.
WITH items AS (
    UPDATE content_items SET status = 'published', updated_at = now()
    WHERE status = 'draft' AND slug IN (
        'lavthavati-vikrala', 'yuge-atthavis', 'trigunatmak-traimurti',
        'durge-durghat-bhari', 'satrane-uddane',
        'sankatnashan-ganesh-stotra', 'shiv-panchakshar-stotra',
        'vakratunda-mahakaya', 'mahamrityunjaya', 'gayatri-mantra',
        'sarvamangal-mangalye', 'manojavam-marutatulyavegam',
        'haldi-doodh', 'ale-madh', 'ova-pachan', 'jire-pani',
        'khobrel-tel', 'padabhyang'
    )
    RETURNING id
)
UPDATE content_texts SET review_status = 'published'
WHERE review_status = 'draft' AND content_id IN (SELECT id FROM items);
