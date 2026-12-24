Extension { #name : 'Dictionary' }

{ #category : '*Yjs-Core' }
Dictionary >> acceptYjsVisitor: aVisitor [

	^ aVisitor visitDictionary: self
]
