"""Symptom-based plant disease and pest guidance routes."""

import os
import uuid
from pathlib import Path

from flask import Blueprint, current_app, jsonify, request
from werkzeug.utils import secure_filename

from app.models.advisory import DiseaseGuide
from app.models.crop import Crop
from app.services.advisory_service import match_diseases_by_symptoms
from app.utils.localization import DISEASE_DISCLAIMER, normalize_lang

diseases_bp = Blueprint("diseases", __name__, url_prefix="/api/diseases")


def _allowed_image(filename: str) -> bool:
    if "." not in filename:
        return False
    ext = filename.rsplit(".", 1)[1].lower()
    return ext in current_app.config.get("ALLOWED_IMAGE_EXTENSIONS", {"png", "jpg", "jpeg", "webp"})


@diseases_bp.get("")
def list_diseases():
    lang = normalize_lang(request.args.get("lang"), "en")
    crop_slug = request.args.get("crop", "").strip().lower()

    q = DiseaseGuide.query
    if crop_slug:
        crop = Crop.query.filter_by(slug=crop_slug).first()
        if not crop:
            return jsonify({"success": False, "error": f"Crop '{crop_slug}' not found."}), 404
        q = q.filter_by(crop_id=crop.id)

    items = [d.to_dict(lang) for d in q.order_by(DiseaseGuide.id.asc()).all()]
    return jsonify(
        {
            "success": True,
            "analysis_mode": "symptom_based_guidance",
            "vision_model_available": False,
            "disclaimer": DISEASE_DISCLAIMER[lang],
            "count": len(items),
            "items": items,
        }
    )


@diseases_bp.post("/diagnose")
def diagnose_disease():
    image_uploaded = False
    stored_filename = None

    if request.content_type and "multipart/form-data" in request.content_type:
        crop_slug = str(request.form.get("crop", "")).strip().lower()
        raw_symptoms = request.form.get("symptoms", "")
        symptoms = [s.strip() for s in raw_symptoms.split(",") if s.strip()]
        lang = normalize_lang(request.form.get("language"), "en")

        file = request.files.get("image")
        if file and file.filename:
            if not _allowed_image(file.filename):
                return (
                    jsonify(
                        {
                            "success": False,
                            "error": "Unsupported image format. Use PNG, JPG, JPEG, or WEBP.",
                        }
                    ),
                    400,
                )
            upload_dir = Path(current_app.config["UPLOAD_FOLDER"])
            upload_dir.mkdir(parents=True, exist_ok=True)
            safe_name = secure_filename(file.filename)
            stored_filename = f"{uuid.uuid4().hex}_{safe_name}"
            file.save(os.path.join(upload_dir, stored_filename))
            image_uploaded = True
    else:
        data = request.get_json(silent=True) or {}
        crop_slug = str(data.get("crop", "")).strip().lower()
        symptoms = data.get("symptoms") or []
        if isinstance(symptoms, str):
            symptoms = [s.strip() for s in symptoms.split(",") if s.strip()]
        lang = normalize_lang(data.get("language"), "en")

    if not crop_slug:
        return jsonify({"success": False, "error": "Crop selection is required."}), 400

    result = match_diseases_by_symptoms(
        crop_slug=crop_slug,
        selected_symptoms=symptoms,
        lang=lang,
        image_uploaded=image_uploaded,
        uploaded_filename=stored_filename,
    )
    if "error" in result:
        return jsonify({"success": False, "error": result["error"]}), 404

    return jsonify({"success": True, **result})
