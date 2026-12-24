Extension { #name : 'OrderedDictionary' }

{ #category : '*Yjs-Core' }
OrderedDictionary >> acceptYjsVisitor: aVisitor [

	^ aVisitor visitDictionary: self
]
