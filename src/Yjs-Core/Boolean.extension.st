Extension { #name : 'Boolean' }

{ #category : '*Yjs-Core' }
Boolean >> acceptYjsVisitor: aVisitor [

	^ aVisitor visitBoolean: self
]
