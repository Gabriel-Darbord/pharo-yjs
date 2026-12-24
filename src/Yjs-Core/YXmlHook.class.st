"
I am a node of an XML document whose look another program decides, by my `hookName`. What that program needs to know is in me, as in a YMap.

Yjs still reads and writes me, but no editor that is in use today makes me.

Reference: `YXmlHook.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YXmlHook',
	#superclass : 'YMap',
	#traits : 'TYXmlNode',
	#classTraits : 'TYXmlNode classTrait',
	#instVars : [
		'hookName'
	],
	#category : 'Yjs-Core-Types',
	#package : 'Yjs-Core',
	#tag : 'Types'
}

{ #category : 'instance creation' }
YXmlHook class >> named: aString [

	^ self new setHookName: (YValue keyFrom: aString)
]

{ #category : 'reading' }
YXmlHook class >> readNewFrom: aDecoder [

	^ self new setHookName: aDecoder readKey
]

{ #category : 'copying' }
YXmlHook >> copyEmptyType [

	^ self class named: hookName
]

{ #category : 'accessing' }
YXmlHook >> hookName [

	^ hookName
]

{ #category : 'initialization' }
YXmlHook >> initialize [

	super initialize.
	hookName := ''
]

{ #category : 'obfuscating' }
YXmlHook >> obfuscateWith: anObfuscator [

	hookName := anObfuscator nodeNameFor: hookName kind: 'hook'
]

{ #category : 'initialization' }
YXmlHook >> setHookName: aString [

	hookName := aString
]

{ #category : 'writing' }
YXmlHook >> writeOn: anEncoder [

	super writeOn: anEncoder.
	anEncoder writeKey: hookName
]
