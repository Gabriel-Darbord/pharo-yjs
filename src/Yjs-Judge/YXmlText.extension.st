Extension { #name : 'YXmlText' }

{ #category : '*Yjs-Judge' }
YXmlText >> encodeForJudge: anEncoder [

	^ anEncoder kind: 'xmlText' value: (anEncoder encodeDelta: self asDelta) attributes: self attributes
]
