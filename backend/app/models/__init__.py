"""Export all ORM models for convenient importing and migrations."""

from app.models.advisory import DiseaseGuide, FertilizerGuide
from app.models.conversation import Conversation
from app.models.crop import Crop, CropRecommendation
from app.models.market import MarketPrice
from app.models.notification import Notification
from app.models.scheme import GovernmentScheme
from app.models.user import FarmerProfile, User
from app.models.weather import WeatherRecord

__all__ = [
    "User",
    "FarmerProfile",
    "Crop",
    "CropRecommendation",
    "FertilizerGuide",
    "DiseaseGuide",
    "WeatherRecord",
    "GovernmentScheme",
    "MarketPrice",
    "Conversation",
    "Notification",
]
