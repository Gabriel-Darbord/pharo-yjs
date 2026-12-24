Extension { #name : 'YText' }

{ #category : '*Yjs-Judge' }
YText >> encodeForJudge: anEncoder [

	^ anEncoder kind: 'text' value: (anEncoder encodeDelta: self asDelta) attributes: self attributes
]
