"""
Analytics event and metric models.
"""

from typing import Optional, Dict, Any
from datetime import datetime
from pydantic import BaseModel, Field, ConfigDict
from uuid import UUID


class AnalyticsEvent(BaseModel):
    """Analytics event model from database."""
    model_config = ConfigDict(from_attributes=True)
    
    id: UUID
    event_id: UUID
    event_type: str
    timestamp: datetime
    user_id: UUID
    family_unit_id: UUID
    session_id: Optional[UUID] = None
    metadata: Dict[str, Any] = Field(default_factory=dict)
    created_at: datetime
    
class AnalyticsMetric(BaseModel):
    """Analytics metric model from database."""
    model_config = ConfigDict(from_attributes=True)
    
    id: UUID
    metric_name: str
    metric_type: str = Field(..., pattern="^(count|gauge|histogram|timer)$")
    value: float
    labels: Dict[str, Any] = Field(default_factory=dict)
    timestamp: datetime
    created_at: datetime
    
class EventMetadata(BaseModel):
    """Base class for event metadata."""
    model_config = ConfigDict(extra="allow")

