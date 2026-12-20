
from transformers import AutoTokenizer, AutoModelForSeq2SeqLM
import torch

MODEL_PATH = "./SkillPilot_Academic_Summarization_V2"

print("Loading tokenizer...")

tokenizer = AutoTokenizer.from_pretrained(
    MODEL_PATH,
    local_files_only=True
)

print("Loading trained model...")

model = AutoModelForSeq2SeqLM.from_pretrained(
    MODEL_PATH,
    local_files_only=True
)

model.eval()

print("Model loaded successfully!")

text = """
Artificial intelligence is a branch of computer science that focuses
on developing machines capable of performing tasks that normally
require human intelligence. These tasks include learning, reasoning,
problem solving, and understanding language. Machine learning is
an important part of artificial intelligence because it allows
computers to learn patterns from data and improve their performance.
"""

input_text = "summarize: " + text

inputs = tokenizer(
    input_text,
    return_tensors="pt",
    max_length=512,
    truncation=True
)

print("\nGenerating summary...")

with torch.no_grad():
    outputs = model.generate(
        **inputs,
        max_new_tokens=128,
        num_beams=4,
        early_stopping=True
    )

summary = tokenizer.decode(
    outputs[0],
    skip_special_tokens=True
)

print("\n========== ACADEMIC SUMMARY ==========")
print(summary)
print("======================================")
